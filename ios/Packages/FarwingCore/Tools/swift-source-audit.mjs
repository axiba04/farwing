// Small lexical checks supplement tree-sitter; they are not a Swift type checker.
export function maskSwiftLiterals(source) {
    const out = source.split('');
    const blank = (from, to, token = false) => { for (let i=from;i<to;i++) if (out[i] !== '\n' && out[i] !== '\r') out[i]=' '; if (token) out[from]='0'; };
    let i=0;
    while(i<source.length) {
        if(source.startsWith('//',i)) { const end=source.indexOf('\n',i); const stop=end<0?source.length:end;blank(i,stop);i=stop;continue; }
        if(source.startsWith('/*',i)) { const from=i;let depth=1;i+=2;while(i<source.length&&depth){if(source.startsWith('/*',i)){depth++;i+=2;}else if(source.startsWith('*/',i)){depth--;i+=2;}else i++;}blank(from,i);continue; }
        const raw=source.slice(i).match(/^(#*)("""|")/);
        if(raw) {
            const from=i, hashes=raw[1], delimiter=raw[2]+hashes;i+=raw[0].length;
            while(i<source.length) {
                if(source.startsWith('\\'+hashes,i)){i+=hashes.length+2;continue;}
                if(source.startsWith(delimiter,i)){i+=delimiter.length;break;}
                i++;
            }
            blank(from,i,true);continue;
        }
        i++;
    }
    return out.join('');
}
export function wrappedMultiBindings(source) {
    const code=maskSwiftLiterals(source), findings=[];
    const wrappers=/@(?:SwiftUI\.|Combine\.)?(State|Published|Binding|ObservedObject|StateObject|Environment|EnvironmentObject|FocusState)\b/g;
    for(const match of code.matchAll(wrappers)) {
        let start=match.index+match[0].length, paren=0;
        // Skip attribute arguments and modifiers, including attributes on separate lines.
        let declaration=-1;
        for(let i=start;i<code.length;i++) {
            if(code[i]==='(')paren++;else if(code[i]===')')paren--;
            if(!paren&&/\bvar\b/.test(code.slice(i,i+3))&&!/[\w]/.test(code[i-1]??'')&&!/[\w]/.test(code[i+3]??'')){declaration=i+3;break;}
            if(!paren&&[';','{','}'].includes(code[i]))break;
        }
        if(declaration<0)continue;
        const stack=[];let previous='';
        for(let i=declaration;i<code.length;i++) {
            const c=code[i];
            if(!stack.length) {
                if(c===','){findings.push({index:match.index,wrapper:match[1]});break;}
                if(c===';'||c==='}')break;
                if(c==='\n' && previous!=='=' && !code.slice(i+1).trimStart().startsWith(','))break;
            }
            if('([{'.includes(c))stack.push({'(' : ')','[':']','{':'}'}[c]);
            else if(c==='<') {
                // Generic type argument lists can contain commas. Comparison operators do not.
                if(/[\w?.]/.test(code[i-1]??'') && /^\s*[\w\[(]/.test(code.slice(i+1)) && /^[^\n;{}=]*>/.test(code.slice(i+1)))stack.push('>');
            } else if(stack.at(-1)===c)stack.pop();
            if(!/\s/.test(c))previous=c;
        }
    }
    return findings;
}
export function unsupportedIosApis(source) {
    const code=maskSwiftLiterals(source), findings=[];
    for(const pattern of [/@Observable\b/g,/\bContentUnavailableView\b/g,/\.sensoryFeedback\s*\(/g,/\.presentationBackground(?:Interaction)?\b/g,/\.presentationCornerRadius\b/g,/\.safeAreaPadding\b/g,/\.scrollTarget(?:Layout|Behavior)\b/g,/\.symbolEffect\b/g]) {
        for(const match of code.matchAll(pattern))findings.push({index:match.index,api:match[0]});
    }
    for(const match of code.matchAll(/\.onChange\s*\(/g)) {
        const start=match.index+match[0].length;let end=start,depth=1;
        while(end<code.length&&depth){if(code[end]==='(')depth++;if(code[end]===')')depth--;end++;}
        const args=code.slice(start,end-1), closure=code.slice(end).match(/^\s*\{\s*(?:\[[^\]]*\]\s*)?\w+\s*,\s*\w+\s+in/);
        if(closure||/\binitial\s*:/.test(args))findings.push({index:match.index,api:'.onChange with iOS 17 signature'});
    }
    return findings;
}

function closingBrace(code, open) {
    let depth=1, end=open+1;
    for(;end<code.length&&depth;end++) { if(code[end]==='{')depth++;if(code[end]==='}')depth--; }
    return end-1;
}
export function inheritedViewProperties(source) {
    const code=maskSwiftLiterals(source), findings=[];
    const classes=[...code.matchAll(/\bclass\s+(\w+)\s*:\s*(?:UIKit\.)?(\w+)[^{]*\{/g)];
    const views=new Set(['UIView','UIControl','UITextView','UITextField','UIScrollView','UIImageView','UIButton','UILabel']);
    for(let pass=0;pass<classes.length;pass++)for(const c of classes)if(views.has(c[2]))views.add(c[1]);
    const inherited=new Set(['center','frame','bounds','transform','alpha','backgroundColor','window','superview','subviews','layer','isHidden','isOpaque','isUserInteractionEnabled','contentMode','clipsToBounds','safeAreaInsets','layoutMargins','gestureRecognizers','tintColor','tag']);
    for(const c of classes) {
        if(!views.has(c[2]))continue;
        const start=c.index+c[0].length, end=closingBrace(code,start-1);
        const body=code.slice(start,end);let cursor=0,depth=0;
        for(const binding of body.matchAll(/\b(?:var|let)\s+(`?\w+`?)/g)) {
            for(;cursor<binding.index;cursor++){if(body[cursor]==='{')depth++;if(body[cursor]==='}')depth--;}
            if(depth!==0||!inherited.has(binding[1].replaceAll('`','')))continue;
            const prefix=body.slice(Math.max(body.lastIndexOf('\n',binding.index),body.lastIndexOf(';',binding.index))+1,binding.index);
            if(/\boverride\b/.test(prefix))continue;
            findings.push({index:start+binding.index,property:binding[1],type:c[1]});
        }
    }
    return findings;
}
export function untypedRtcVoid(source) {
    const code=maskSwiftLiterals(source),findings=[];
    for(const call of code.matchAll(/\brtcAwait\s*\{/g)) {
        const open=call.index+call[0].lastIndexOf('{'),body=code.slice(open+1,closingBrace(code,open));
        if(!/\.success\s*\(\s*(?:\(\s*\)|Void\s*\(\s*\))\s*\)/.test(body))continue;
        const prefix=code.slice(Math.max(0,call.index-200),call.index);
        const explicitResult=/\b(?:let|var)\s+\w+\s*:\s*(?:Void|\(\s*\))\s*=\s*try[?!]?\s+await\s*$/.test(prefix);
        const explicitCallback=/^\s*\(?\s*\w+\s*:\s*\(\s*Result\s*<\s*Void\s*,/.test(body);
        if(!explicitResult&&!explicitCallback)findings.push({index:call.index});
    }
    return findings;
}
export function webRtcObjectIdentity(source) {
    const code=maskSwiftLiterals(source),findings=[],names=new Set();
    // Track explicitly typed wrappers and inferred casts. Swift-owned ForwardLeg and
    // MetalDrawObserver still legitimately use identity, so do not ban === globally.
    const rtc='RTC(?:PeerConnection|MediaStreamTrack|VideoTrack|AudioTrack|RtpReceiver|RtpSender|RtpTransceiver|DataChannel|MediaStream)';
    for(const m of code.matchAll(new RegExp('\\b(\\w+)\\s*:\\s*(?:WebRTC\\.)?'+rtc+'\\b','g')))names.add(m[1]);
    for(const m of code.matchAll(new RegExp('\\b(?:let|var)\\s+(\\w+)\\s*=\\s*[^;\\n{}]*?\\bas[?!]?\\s+(?:WebRTC\\.)?'+rtc+'\\b','g')))names.add(m[1]);
    for(const m of code.matchAll(/([\w$]+(?:[?.!]+\w+)*[?!]?)\s*(===|!==)\s*([\w$]+(?:[?.!]+\w+)*[?!]?)/g)) {
        const wrapper=expression=>expression.split(/[?.!]+/).some(n=>names.has(n))||(/\bimport WebRTC\b/.test(code)&&/\.(?:receiver|track)[?!]?$/.test(expression));
        if(wrapper(m[1])||wrapper(m[3]))findings.push({index:m.index});
    }
    return findings;
}
