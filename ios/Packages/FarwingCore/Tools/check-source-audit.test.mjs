import assert from 'node:assert/strict';
import {wrappedMultiBindings,unsupportedIosApis,inheritedViewProperties,untypedRtcVoid,webRtcObjectIdentity} from './swift-source-audit.mjs';
let checked=0;
function bad(s){assert.equal(wrappedMultiBindings(s).length,1,s);checked++;}
function good(s){assert.equal(wrappedMultiBindings(s).length,0,s);checked++;}
for(const wrapper of ['State','Published','Binding','ObservedObject','StateObject','Environment','EnvironmentObject','FocusState'])bad(`@${wrapper} private var a = false, b = false`);
bad('@Environment(\\.scenePhase) var a: ScenePhase, b: ScenePhase');
bad('@State\nprivate var a = [1,2],\n b = [3,4]');
bad('@Published var a: Dictionary<String, Int> = [:], b = 0');
bad('@State var a = make(x: 1, y: 2), b = 0');
bad('@State var a = 1 < 2, b = 0');
good('@State var a = make(x: 1, y: 2)\n@State var b = false');
good('@State var a: Dictionary<String, Int> = [:]');
good('@State var a = (1, 2)\n@State var b = ["x": 1, "y": 2]');
good('@State var a = "a,b"; @Published var b = ""');
good('// @State var a=1,b=2\nlet text = #"@State var a=1,b=2"#');
good('/* @State var a=1,b=2 /* nested */ */\n@State private var value = false');
good('@State var items: [String] = []\nfunc f() { let a=0,b=1 }');
good('@State var make = { x,y in (x,y) }');
assert.equal(unsupportedIosApis('view.onChange(of: x) { old, new in print(new) }').length,1);checked++;
assert.equal(unsupportedIosApis('view.onChange(of: x) { value in f(value) }').length,0);checked++;
assert.equal(unsupportedIosApis('view.onChange(of: f(x, y)) { value in f(value) }\n.sheet { Picker { a,b in } }').length,0);checked++;
assert.equal(unsupportedIosApis('view.onChange(\n of: x\n) { old, new in }').length,1);checked++;
for(const api of ['presentationBackground','presentationBackgroundInteraction','presentationCornerRadius','safeAreaPadding','sensoryFeedback']){assert.equal(unsupportedIosApis(`view.${api}(.clear)`).length,1);checked++;}
for(const [source,count] of [
    ['class Surface: UIView { private var center = CGPoint.zero }',1],
    ['class Surface: UIView { var pinchCenter = CGPoint.zero; func move() { let center = CGPoint.zero } }',0],
    ['class Surface: UIView { override var center: CGPoint { get { super.center } set { super.center = newValue } } }',0],
    ['class Child: Surface { var bounds = CGRect.zero }\nclass Surface: UIView {}',1],
    ['class Model { var center = CGPoint.zero }',0],
    ['class Surface: UIView { func move() { let frame = CGRect.zero }; private var alpha = 0.5 }',1],
    ['// class Surface: UIView { var center = 0 }',0],
]) { assert.equal(inheritedViewProperties(source).length,count,source);checked++; }
for(const [source,count] of [
    ['try await rtcAwait { done in callback { done(.success(())) } }',1],
    ['let _: Void = try await rtcAwait { done in callback { done(.success(())) } }',0],
    ['let result: () = try await rtcAwait { done in done(.success(())) }',0],
    ['return try await rtcAwait { done in callback { done(.success(sdp)) } }',0],
    ['let result = try await rtcAwait { done in done(.success(Void())) }',1],
    ['// try await rtcAwait { done in done(.success(())) }',0],
]) { assert.equal(untypedRtcVoid(source).length,count,source);checked++; }
for(const [source,count] of [
    ['func f(receiver: RTCRtpReceiver) { x.receiver === receiver }',1],
    ['let track = receiver.track as? RTCVideoTrack; track !== video',1],
    ['import WebRTC\ntransceiver.receiver === receiver',1],
    ['var track: RTCVideoTrack?; self.track !== next',1],
    ['let track: RTCVideoTrack?; track?.trackId == next?.trackId',0],
    ['import WebRTC\nforwardLeg === leg; metal.delegate === drawObserver',0],
    ['// var track: RTCVideoTrack; track === other',0],
]) { assert.equal(webRtcObjectIdentity(source).length,count,source);checked++; }
console.log(`${checked} Swift source-audit regression cases passed.`);
