// Run from the repository root. --record captures the exact Android reference inputs.
import fs from 'node:fs';
import path from 'node:path';
import { createHash } from 'node:crypto';
const output = 'ios/Packages/FarwingCore/Tools/android-source-manifest.json';
function walk(dir) { return fs.readdirSync(dir,{withFileTypes:true}).flatMap(e => e.isDirectory()?walk(path.join(dir,e.name)):e.name.endsWith('.kt')?[path.join(dir,e.name).replaceAll('\\','/')]:[]); }
const selected = new Set([
  'FppPeerTransport','RemoteInputEngine','QosMonitor','BulkTransfer','ClipboardEngine','AnnotationEngine','FileTransferEngine',
  'AppPreferences','DeviceDisplayPreference','SessionShortcuts','SessionDisplayQuality','SessionDisplayRestore','SessionExitGuard',
  'SessionToolbarStateMachine','SessionToolbar','ToolbarDock','PointerEdgeMath','SessionViewportMath','ShortcutComposer',
  'CursorPolicy','SessionNetworkStatus','QosLagAdvisor','PlaybackStallDetector','SessionKeyboardSheet',
  'CryptoTest','WireGoldenTest','FppTest','FppSessionTest','JsonTest','AppStateTest','SessionToolbarTest','LowLatencyStatusTest',
  'ClipboardAndAnnotationTest','FileTransferEngineTest','RemoteInputEngineTest','QosMonitorTest','SessionDisplayRestoreTest',
  'SessionExitGuardTest','SessionViewportMathTest','PointerEdgeMathTest','PlaybackStallDetectorTest','QosLagAdvisorTest'
]);
const files = [...walk('android/core-protocol/src'),...walk('android/core-network/src'),...walk('android/core-rtc/src'),...walk('android/app/src')]
  .filter(file => file.startsWith('android/core-protocol/') || file.startsWith('android/core-network/') || selected.has(path.basename(file,'.kt'))).sort();
const hash = file => createHash('sha256').update(fs.readFileSync(file)).digest('hex');
const current = Object.fromEntries(files.map(file=>[file,hash(file)]));
if(process.argv.includes('--record')) { fs.writeFileSync(output,JSON.stringify({format:1,sources:current},null,2)+'\n'); console.log(`Recorded ${files.length} Android source hashes.`); }
else {
  const saved = JSON.parse(fs.readFileSync(output)).sources;
  const changed = [...new Set([...Object.keys(saved),...files])].filter(file=>saved[file]!==current[file]);
  if(changed.length) { console.error('Android references changed since port:\n'+changed.join('\n')); process.exitCode=1; }
  else console.log(`${files.length} Android source hashes match the recorded reference set.`);
}
