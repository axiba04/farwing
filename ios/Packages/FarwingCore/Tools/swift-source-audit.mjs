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
