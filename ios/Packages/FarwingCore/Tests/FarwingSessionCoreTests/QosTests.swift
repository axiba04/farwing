import XCTest
import FarwingProtocol
@testable import FarwingSessionCore

final class QosTests: XCTestCase {
    func testUuHudOrderBandwidthThresholdsAndTelemetryRows() {
        let qos = QosSnapshot(rttMs: 185,lossPercent: 12.3,incomingKbps: 15500,receiveFps: 60,decodeFps: 58,renderFps: 57,decodeDelayMs: 8,width: 1920,height: 1080,codec: "H264",localCandidateType: "host",remoteCandidateType: "host",frameDelayMs: 40,hardwareDecoder: true,lan: true)
        let status = SessionNetworkStatus(qos: qos,forwarded: false,elapsedSeconds: 3661,network: "Wi-Fi",track: nil,lowLatencyDecoder: .active,stream: .init(quality: Fpp.Quality.custom.rawValue,bitrateKbps: 15500))
        XCTAssertEqual(status.compact(),"01:01:01\nUDP LAN\n57 fps\n15.5 Mbps\n185 ms\n40 ms frm.\n12.3% loss\n15.5 Mbps")
        XCTAssertEqual(status.hudLines().count,8); XCTAssertEqual(status.hudLines()[4].severity,.red); XCTAssertEqual(status.hudLines()[5].severity,.amber)
        let rows = Dictionary(uniqueKeysWithValues: status.rows().map { ($0.title,$0.value) })
        XCTAssertEqual(rows["低延迟解码"],"已启用"); XCTAssertEqual(rows["分辨率"],"1920×1080"); XCTAssertEqual(rows["带宽占用"],"15.5 Mbps"); XCTAssertEqual(rows.count,17)
        XCTAssertEqual(formatBandwidth(0.5),"500 bps"); XCTAssertEqual(formatBandwidth(1),"1.0 Kbps"); XCTAssertEqual(formatBandwidth(999),"999.0 Kbps"); XCTAssertEqual(formatBandwidth(1000),"1.0 Mbps")
        XCTAssertEqual(formatBandwidth(.nan),"—"); XCTAssertEqual(formatBandwidth(-1),"—")
        XCTAssertEqual(hudRttSeverity(99),.normal); XCTAssertEqual(hudRttSeverity(100),.amber); XCTAssertEqual(hudRttSeverity(150),.amber); XCTAssertEqual(hudRttSeverity(151),.red)
        XCTAssertEqual(hudLossSeverity(5),.normal); XCTAssertEqual(hudLossSeverity(10),.amber); XCTAssertEqual(hudLossSeverity(10.1),.red)
        XCTAssertEqual(hudFrameSeverity(35),.normal); XCTAssertEqual(hudFrameSeverity(60),.amber); XCTAssertEqual(hudFrameSeverity(61),.red)
        XCTAssertEqual(lowLatencyDecoderLabel(.fallbackStock),"已回退原始配置"); XCTAssertEqual(durationLabel(-1),"00:00:00")
    }
    func testAdvisorDebouncePriorityRecoveryCooldown() {
        var advisor = QosLagAdvisor(); let network = QosSnapshot(warnings: [.highRtt,.decodeLag,.mobileHighBitrate])
        XCTAssertNil(advisor.sample(network,nowMs: 0)); XCTAssertNil(advisor.sample(network,nowMs: 500)); XCTAssertEqual(advisor.sample(network,nowMs: 1000),.network)
        XCTAssertEqual(advisor.sample(.init(),nowMs: 1500),.network); XCTAssertNil(advisor.sample(.init(),nowMs: 2000))
        XCTAssertNil(advisor.sample(.init(warnings: [.decodeLag]),nowMs: 2500)); XCTAssertEqual(advisor.sample(.init(warnings: [.decodeLag]),nowMs: 4000),.decode)
        advisor.ignore(nowMs: 4000); XCTAssertNil(advisor.sample(network,nowMs: 33999)); XCTAssertNil(advisor.sample(network,nowMs: 34000)); XCTAssertEqual(advisor.sample(network,nowMs: 35500),.network)
        advisor.reset(); XCTAssertNil(advisor.advice)
        XCTAssertEqual(rttSeverity(80),.amber); XCTAssertEqual(lossSeverity(3),.red)
    }
    func testCalculatorUsesDeltasActiveTrackAndJitterBufferNotPresentationTime() {
        func sample(_ time: Double,_ bytes: Int,_ packets: Int,_ decoded: Int,_ received: Int,_ lost: Int,_ decodeTime: Int,_ bufferTime: Int) -> StatsSample {
            .init(timestampUs: time,values: [
                .init(id: "video",type: "inbound-rtp",members: ["kind":.string("video"),"mid":.string("active"),"transportId":.string("transport"),"bytesReceived":.number(String(bytes)),"packetsReceived":.number(String(packets)),"packetsLost":.number(String(lost)),"framesDecoded":.number(String(decoded)),"framesReceived":.number(String(received)),"totalDecodeTime":.number(String(decodeTime)),"jitterBufferDelay":.number(String(bufferTime)),"jitterBufferEmittedCount":.number(String(decoded)),"powerEfficientDecoder":.bool(true)]),
                .init(id: "transport",type: "transport",members: ["selectedCandidatePairId":.string("pair")]),
                .init(id: "pair",type: "candidate-pair",members: ["currentRoundTripTime":.number("0.18"),"localCandidateId":.string("local"),"remoteCandidateId":.string("remote")]),
                .init(id: "local",type: "local-candidate",members: ["candidateType":.string("host"),"address":.string("192.168.1.2")]),
                .init(id: "remote",type: "remote-candidate",members: ["candidateType":.string("host"),"address":.string("192.168.1.3")])])
        }
        var calculator = QosCalculator(); _ = calculator.update(sample(0,0,0,0,0,0,0,0),activeMid: "active",renderedFrames: 0)
        let value = calculator.update(sample(1_000_000,2_000_000,97,40,60,3,1,2),activeMid: "active",renderedFrames: 30,mobile: true)
        XCTAssertEqual(value.incomingKbps,16000); XCTAssertEqual(value.lossPercent,3); XCTAssertEqual(value.decodeDelayMs,25); XCTAssertEqual(value.frameDelayMs,50); XCTAssertEqual(value.renderFps,30)
        XCTAssertTrue(value.lan); XCTAssertEqual(value.warnings,[.highRtt,.highPacketLoss,.decodeLag,.mobileHighBitrate])
        XCTAssertTrue(QosCalculator.privateAddress("fd00::1")); XCTAssertFalse(QosCalculator.privateAddress("8.8.8.8"))
    }
}
