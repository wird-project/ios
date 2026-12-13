const root=await figma.getNodeByIdAsync(arg.id); if(!root)return 'no node '+arg.id;
const D=arg.depth??8,MAX=arg.max??200,out=[],used=new Map(),ov=new Map(),M=figma.mixed;
const r=x=>x===M?'mixed':typeof x==='number'?Math.round(x*100)/100:x,q=s=>JSON.stringify(s.length>50?s.slice(0,49)+'…':s);
const hx=(c,o=1)=>{const a=(c.a??1)*o;return '#'+[c.r,c.g,c.b].map(v=>Math.round(v*255).toString(16).padStart(2,'0')).join('').toUpperCase()+(a<.999?'@'+Math.round(a*100)+'%':'')};
const vn=async id=>{if(!used.has(id))used.set(id,await figma.variables.getVariableByIdAsync(id));return used.get(id)?.name??'?'};
const col=id=>figma.variables.getVariableCollectionByIdAsync(id);
const paint=async p=>{const g=p.gradientStops,b=p.boundVariables?.color;let s=p.type==='SOLID'?hx(p.color,p.opacity):p.type==='IMAGE'?'IMAGE '+p.scaleMode+(p.scaleMode==='CROP'?JSON.stringify(p.imageTransform.map(a=>a.map(r))):''):p.type.slice(9)+'['+g.map(x=>r(x.position)+' '+hx(x.color)).join(', ')+'] t'+JSON.stringify(p.gradientTransform.map(a=>a.map(r)));
 if(p.type!=='SOLID'&&p.opacity<1)s+=' @'+r(p.opacity*100)+'%';if(b)s+='='+await vn(b.id);if(p.blendMode!=='NORMAL')s+=' '+p.blendMode;return(p.visible===false?'OFF:':'')+s};
const paints=async a=>a===M?'mixed':(await Promise.all(a.map(paint))).join(' + ');
const go=async(n,d)=>{if(out.length>=MAX)return;const p=n.parent,t=['  '.repeat(d)+n.type.slice(0,5)+' '+q(n.name)+' '+n.id.split(';').pop()+' '+r(n.width)+'×'+r(n.height)],add=(c,s)=>c&&t.push(s);
 const abs=n.layoutPositioning==='ABSOLUTE';add(d&&(abs||!p.layoutMode||p.layoutMode==='NONE'),(abs?'ABS':'')+'@'+r(n.x)+','+r(n.y));add(!n.visible,'HIDDEN');
 const z=n.layoutSizingHorizontal;add(z&&(z!=='FIXED'||n.layoutSizingVertical!=='FIXED'),'w:'+z+' h:'+n.layoutSizingVertical);
 for(const k of['minWidth','maxWidth','minHeight','maxHeight'])add(n[k]!=null,k+' '+r(n[k]));
 add(n.layoutMode&&n.layoutMode!=='NONE',n.layoutMode?.[0]+(n.layoutWrap==='WRAP'?'wrap':'')+' gap'+(n.primaryAxisAlignItems==='SPACE_BETWEEN'?'auto':r(n.itemSpacing))+' pad(t/r/b/l)'+[n.paddingTop,n.paddingRight,n.paddingBottom,n.paddingLeft].map(r).join('/')+' '+n.primaryAxisAlignItems+'/'+n.counterAxisAlignItems);
 add(n.cornerRadius,'r'+(n.cornerRadius===M?[n.topLeftRadius,n.topRightRadius,n.bottomRightRadius,n.bottomLeftRadius].map(r).join('/'):r(n.cornerRadius))+(n.cornerSmoothing?' smooth'+r(n.cornerSmoothing):''));
 add(n.clipsContent,'clip');add(n.isMask,'MASK:'+n.maskType);add(n.opacity<1,'opacity '+r(n.opacity));add(n.rotation,'rot '+r(n.rotation));add(n.blendMode&&!/PASS|NORMAL/.test(n.blendMode),'blend '+n.blendMode);
 if(n.fills===M||n.fills?.length)t.push('fill '+await paints(n.fills));
 if(n.strokes?.length)t.push('stroke '+r(n.strokeWeight)+' '+n.strokeAlign+(n.strokeCap==='ROUND'?' ROUND':'')+' '+await paints(n.strokes));
 for(const e of n.effects||[])t.push((e.visible?'':'OFF:')+'fx '+e.type+' '+(e.blurType==='PROGRESSIVE'?r(e.startRadius)+'→':'')+r(e.radius)+(e.offset?' '+r(e.offset.x)+','+r(e.offset.y)+' '+hx(e.color):''));
 if(n.type==='TEXT'){const f=n.fontName,h=n.lineHeight,s=n.textStyleId&&n.textStyleId!==M&&await figma.getStyleByIdAsync(n.textStyleId);t.push(q(n.characters)+' '+(s?'style:'+s.name:'no style')+' '+(f===M?'mixed':f.family+' '+f.style)+' '+r(n.fontSize)+'/'+(h===M?'mixed':h.unit==='AUTO'?'auto':r(h.value)+(h.unit==='PERCENT'?'%':''))+' '+n.textAlignHorizontal+(n.textTruncation==='ENDING'?' TRUNC':'')+(n.maxLines?' lines'+n.maxLines:''))}
 const bv=[];for(const[k,v]of Object.entries(n.boundVariables||{})){const a=Array.isArray(v)?v[0]:v;if(a?.id&&!/fills|strokes|letterS|fontSt|fontFa|effects|textR/.test(k))bv.push(k+'='+await vn(a.id))}add(bv.length,'vars{'+bv.join(' ')+'}');
 const pr=Object.entries(n.componentPropertyReferences||{});add(pr.length,'props{'+pr.map(([k,v])=>k+'←'+v.split('#')[0]).join(', ')+'}');
 for(const[c,m]of Object.entries(n.explicitVariableModes||{})){const x=await col(c);t.push('MODE '+x?.name+':'+x?.modes.find(y=>y.modeId===m)?.name)}
 let stop=false;if(n.type==='INSTANCE'){const m=await n.getMainComponentAsync();for(const o of n.overrides)if(!ov.has(o.id))ov.set(o.id,o.overriddenFields);const cp=Object.entries(n.componentProperties).filter(([,v])=>v.type==='BOOLEAN'||v.type==='TEXT');
  t.push('→ '+(m?.remote?'(kit) ':'')+(m?.parent?.type==='COMPONENT_SET'?m.parent.name+' ':'')+q(m?.name??'?')+' '+m?.id+(cp.length?' {'+cp.map(([k,v])=>k.split('#')[0]+'='+String(v.value).slice(0,24)).join(', ')+'}':''));stop=d>0&&(arg.flat||m?.remote&&!arg.kit)}
 add(ov.has(n.id),'OVR['+ov.get(n.id)?.join(' ')+']');out.push(t.join(' · ')+(stop?' · not opened':''));
 if(n.children&&!stop)if(d<D)for(const k of n.children)await go(k,d+1);else out.push('  '.repeat(d+1)+'… '+n.children.length+' deeper')};
const set=root.type==='COMPONENT_SET'?root:root.parent?.type==='COMPONENT_SET'?root.parent:root.type==='COMPONENT'?root:null;
if(set){out.push('SET '+set.name+' '+set.id,'DESC '+set.description.slice(0,arg.desc??300),'PROPS '+Object.entries(set.componentPropertyDefinitions).map(([k,v])=>k.split('#')[0]+(v.variantOptions?': '+v.variantOptions.join(' | '):v.type==='BOOLEAN'?'?'+v.defaultValue:' '+v.type)).join('; '))}
if(root.type==='COMPONENT_SET')for(const c of root.children)out.push(c.id+' '+c.name+' '+r(c.width)+'×'+r(c.height));else await go(root,0);
if(out.length>=MAX)out.push('CUT at '+MAX+' lines');
const val=async(x,m,i=0)=>{if(x?.type!=='VARIABLE_ALIAS')return typeof x==='object'?hx(x):r(x);const a=await figma.variables.getVariableByIdAsync(x.id);return a&&i<5?val(a.valuesByMode[m]??Object.values(a.valuesByMode)[0],m,i+1):'?'};
for(const v of used.values()){if(!v)continue;const c=await col(v.variableCollectionId),ms=(c?.modes??[]).filter(m=>c.name!=='Dynamic Type'||/Default|AX1|AX5/.test(m.name)),o=[];for(const m of ms)o.push((ms.length>1?m.name+' ':'')+await val(v.valuesByMode[m.modeId],m.modeId));out.push('VAR '+v.name+' ['+c?.name+'] '+o.join(' | '))}
return out.join('\n');
