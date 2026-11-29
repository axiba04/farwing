//! Bounded queues for outbound WebSocket traffic.

use axum::extract::ws::{Message, WebSocket};
use futures_util::{SinkExt, stream::SplitSink};
use std::sync::{
    Arc,
    atomic::{AtomicBool, Ordering},
};
use tokio::sync::{Notify, mpsc};

const CAPACITY: usize = 256;

#[derive(Clone, Debug)]
pub struct Outbox<T> {
    tx: mpsc::Sender<T>,
    overflow: Arc<Overflow>,
}

pub fn channel<T>() -> (Outbox<T>, mpsc::Receiver<T>, Arc<Overflow>) {
    let (tx, rx) = mpsc::channel(CAPACITY);
    let overflow = Arc::new(Overflow::default());
    (Outbox { tx, overflow: Arc::clone(&overflow) }, rx, overflow)
}

impl<T> Outbox<T> {
    pub fn try_send(&self, message: T) -> bool {
        if self.overflow.full.load(Ordering::Acquire) {
            return false;
        }
        match self.tx.try_send(message) {
            Ok(()) => true,
            Err(mpsc::error::TrySendError::Closed(_)) => false,
            Err(mpsc::error::TrySendError::Full(_)) => {
                if !self.overflow.full.swap(true, Ordering::AcqRel) {
                    tracing::debug!("disconnecting a WebSocket with a full outbound queue");
                    self.overflow.wake.notify_one();
                }
                false
            }
        }
    }
}

#[derive(Debug, Default)]
pub struct Overflow {
    full: AtomicBool,
    wake: Notify,
}

impl Overflow {
    /// There is a single reader. The flag keeps cancellation latched between
    /// reads and writes, and Notify wakes it even if a socket write is pending.
    pub(crate) async fn wait(&self) {
        if !self.full.load(Ordering::Acquire) {
            self.wake.notified().await;
        }
    }

    pub(crate) async fn send(&self, sink: &mut SplitSink<WebSocket, Message>, frame: Message) -> bool {
        tokio::select! {
            biased;
            _ = self.wait() => false,
            result = sink.send(frame) => result.is_ok(),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::time::Duration;

    #[tokio::test]
    async fn full_queue_disconnects_only_the_slow_consumer() {
        let (slow, mut stalled, slow_overflow) = channel();
        let (fast, mut reading, fast_overflow) = channel();
        let waiting = tokio::spawn({
            let overflow = Arc::clone(&slow_overflow);
            async move { overflow.wait().await }
        });
        for message in 0..CAPACITY {
            assert!(slow.try_send(message));
            assert!(fast.try_send(message));
            assert_eq!(reading.recv().await, Some(message));
        }
        assert!(!slow.try_send(CAPACITY));
        tokio::time::timeout(Duration::from_secs(1), waiting)
            .await
            .expect("overflow wakes the socket task")
            .unwrap();
        assert_eq!(stalled.len(), CAPACITY);
        assert_eq!(stalled.recv().await, Some(0));
        assert!(!slow.try_send(CAPACITY + 1));
        assert!(fast.try_send(CAPACITY));
        assert_eq!(reading.recv().await, Some(CAPACITY));
        assert!(!fast_overflow.full.load(Ordering::Acquire));
    }
}
