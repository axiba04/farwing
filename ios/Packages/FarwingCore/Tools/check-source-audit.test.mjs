import assert from 'node:assert/strict';
import {wrappedMultiBindings,unsupportedIosApis} from './swift-source-audit.mjs';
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
console.log(`${checked} Swift source-audit regression cases passed.`);
