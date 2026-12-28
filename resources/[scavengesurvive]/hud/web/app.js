(function(){"use strict";var ga=Array.isArray,Np=Array.prototype.indexOf,yr=Array.prototype.includes,va=Array.from,wu=Object.defineProperty,ji=Object.getOwnPropertyDescriptor,Up=Object.getOwnPropertyDescriptors,Op=Object.prototype,Fp=Array.prototype,Ru=Object.getPrototypeOf,Cu=Object.isExtensible;function Bp(i){return typeof i=="function"}const zo=()=>{};function kp(i){for(var e=0;e<i.length;e++)i[e]()}function zp(){var i,e,t=new Promise((n,r)=>{i=n,e=r});return{promise:t,resolve:i,reject:e}}const Ye=2,Zi=4,Ho=8,Iu=1<<24,vn=16,ln=32,ri=64,Go=128,Vo=256,Dt=512,Bt=1024,Lt=2048,tn=4096,Wt=8192,kt=16384,si=32768,Ms=1<<25,ai=65536,_a=1<<17,Hp=1<<18,Ss=1<<19,Gp=1<<20,Xt=1<<25,Tr=1<<21,wi=1<<22,cn=1<<23,Vp=1<<27,_n=1<<26,Ar=Symbol("$state"),Pu=Symbol("component"),Du=Symbol("attributes"),Wo=Symbol("class"),Xo=Symbol("style"),Yo=Symbol("text"),iT=Symbol("hmr anchor"),jo=!!globalThis.document?.contentType&&globalThis.document.contentType.includes("xml"),Wp=1,Xp=2,Lu=4,Yp=8,jp=16,Zp=1,qp=2,Jp=4,Nu={},zt=Symbol("uninitialized"),Zo="http://www.w3.org/1999/xhtml",Kp="http://www.w3.org/2000/svg",Qp="@attach";function $p(){console.warn("https://svelte.dev/e/derived_inert")}function em(){console.warn("https://svelte.dev/e/select_multiple_invalid_value")}function tm(){console.warn("https://svelte.dev/e/svelte_boundary_reset_noop")}let nm=!1;function Uu(i){return i===this.v}function im(i,e){return i!=i?e==e:i!==e||i!==null&&typeof i=="object"||typeof i=="function"}function Ou(i){return!im(i,this.v)}function rm(i){throw new Error("https://svelte.dev/e/lifecycle_outside_component")}function sm(i,e,t){throw new Error("https://svelte.dev/e/each_key_duplicate")}function am(i){throw new Error("https://svelte.dev/e/effect_in_teardown")}function om(){throw new Error("https://svelte.dev/e/effect_in_unowned_derived")}function lm(i){throw new Error("https://svelte.dev/e/effect_orphan")}function cm(){throw new Error("https://svelte.dev/e/effect_update_depth_exceeded")}function Fu(){throw new Error("https://svelte.dev/e/invalid_bundler_config")}function um(){throw new Error("https://svelte.dev/e/state_descriptors_fixed")}function fm(){throw new Error("https://svelte.dev/e/state_prototype_fixed")}function hm(){throw new Error("https://svelte.dev/e/state_unsafe_mutation")}function dm(){throw new Error("https://svelte.dev/e/svelte_boundary_reset_onerror")}let Bu=!1,rT=!1,qo=!1,qi=[];function ku(){var i=qi;qi=[],kp(i)}function Ji(i){if(qi.length===0&&!bs){var e=qi;queueMicrotask(()=>{e===qi&&ku()})}qi.push(i)}function pm(){for(;qi.length>0;)ku()}const mm=-7169;function xn(i,e){i.f=i.f&mm|e}function Es(i){(i.f&Dt)!==0||i.edges===null?xn(i,Bt):xn(i,tn)}let Yt=null;function xa(i){Yt=i}function ys(i,e=!1,t){Yt={p:Yt,i:!1,c:null,e:null,s:i,x:null,r:Je,l:null}}function Ts(i){var e=Yt,t=e.e;if(t!==null){e.e=null;for(var n of t)uf(n)}return e.i=!0,Yt=e.p,Jo(i)}function Jo(i={}){return wu(i,Pu,{value:!0}),i}function zu(){return!0}let Hn=null;function Hu(i,e,t,n){var r=e.map(Ko);{n(r);return}}function gm(i){for(;i.merged!==null;)i=i.merged;return i}function Ko(i){var e=Ye|Lt;return Je!==null&&(Je.f|=Ss),{ctx:Yt,deps:null,dv:null,edges:null,effects:null,equals:Uu,f:e,fn:i,reactions:null,rv:0,v:zt,wv:0,parent:Je,ac:null}}const Gu=Symbol("obsolete");function Ht(i){const e=Ko(i);return Mf(e),e}function vm(i){const e=Ko(i);return e.equals=Ou,e}function _m(i){var e=i.effects;if(e!==null){i.effects=null;for(var t=0;t<e.length;t+=1)Ot(e[t])}}function Ma(i){var e=Je,t=i.parent;if(!fi&&t!==null&&i.v!==zt&&(t.f&(kt|Wt))!==0)return $p(),Es(i),i.v;Pi(t);try{return _m(i),bf(i)}finally{Pi(e)}}function As(i){var e=i;if(hl(e)){var t=jt?.records,n=t?.get(e);n!==void 0&&La(n.deps,n.dv)?(t.delete(e),If(e,n)):Ma(e)}}function Sa(i){var e=Ki,t=e.get(i);if(t!==void 0||Sn!==null&&(i.f&Dt)===0&&(t=ig(i),t!==void 0))return t;var n=Ds,r=jt,s=at.get(i),a=s??i,o=s===void 0?(i.f&_n)!==0:s.assigned,c=r.get_record(i);return o&&!fl((c??i).deps,a.wv)?t=a:c!==void 0&&La(c.deps,c.dv)?t=c:s===void 0&&!o&&i.dv!==null&&La(i.deps,i.dv)?t=i:(Ma(i),t=r.records?.get(i)??i),(i.f&Dt)!==0?e.set(i,t):Sn!==null&&rg(i,t,n),t}function xm(i){if(i.effects!==null)for(const e of i.effects)(e.teardown||(e.f&Vp)!==0)&&(e.teardown?.(),e.fn!==null&&(e.teardown=zo),dl(e),ol(e))}function Vu(i){if(i.effects!==null)for(const e of i.effects)e.teardown&&e.fn!==null&&Ls(e)}let Ri=null,br=null,xt=null,Ea=null,Mt=null;function Qo(i){Mt=i}function ya(i){var e=Mt={reverted_values:new Map(Mt?.reverted_values),derived_cache:new Map,parent:Mt};for(const[t,n]of i??[])e.reverted_values.set(t,n);return e}function Wu(i){for(var e=Mt;e!==null;e=e.parent)e.reverted_values.delete(i),e.derived_cache.clear()}let at=null,Ki=null,jt=null,$o=null;var el=new Set;const sT=new Set;let bs=!1,ws=null,Ta=null;var Xu=0,Qi=null,tl=0;let Mm=1,nl=null;class oi{id=Mm++;started=!1;linked=!0;prev=null;next=null;async_deriveds=new Map;current=new Map;previous=new Map;records=null;folded=[];#t=new Map;#o=new Map;#e=new Map;#n=[];#i=null;#s=new Map;#r=[];#a=new Set;#l=new Set;is_fork=!1;merged=null;merge_requests=new Set;#A=!1;#f=!1;constructor(){br===null?Ri=br=this:(br.next=this,this.prev=br),br=this}#v(){return!1}#h(e){return this.#a.has(e)||(e.f&Xt)!==0&&!this.#l.has(e)}is_skipped(e){for(var t=e;t!==null;t=t.parent)if(this.#h(t))return!0;return!1}is_blocked_by(e,t=null){return!1}is_boundary_ready(e){return!0}skip_effect(e){this.#a.add(e),this.#l.delete(e)}unskip_effect(e){(this.#a.delete(e)||!this.#l.has(e)&&((e.f&Xt)!==0||this.folded.some(t=>t.#a.has(e))))&&this.revalidate_branch(e),this.#l.add(e)}unskip_new_effect(e){this.#l.add(e)}revalidate_branch(e){for(var t=e.first;t!==null;t=t.next){var n=t.f;(n&(kt|Wt))===0&&!this.#h(t)&&((n&(ln|ri|_a))===0&&t.fn!==null&&this.schedule(t,tn),this.revalidate_branch(t))}}#d(){var e=[];for(const s of this.#r)if(!((s.f&kt)!==0||(s.f&(Lt|tn))===0)){for(var t=s,n=!1;t.parent!==null;){t=t.parent;var r=t.f;if((r&(ri|ln))!==0){if((r&Bt)===0){n=!0;break}t.f^=Bt}}n||e.push(t)}return this.#r=[],e}#c(){for(var e=this;e!==null;)e=e.#M()}#M(){if(xt=Ea=this,this.#n.length>0){for(const g of this.#n){var e=this.#e.get(g)??0;e<=1?this.#e.delete(g):this.#e.set(g,e-1)}this.#n.length=0}if(Mt?.derived_cache.clear(),this.started=!0,nl=this.id,this.#s.size>0){for(const[g,v]of this.#s)this.#y(g,v);this.#s.clear()}this.activate();for(var t=ws=[],n=[],r=Ta=[];this.#r.length>0;){Xu++>1e3&&(this.#g(),ym());for(const g of this.#d())try{this.#p(g,t,n)}catch(v){throw il(g,!0),this.#v()||this.discard(),v}if(this.#r.length>0){for(const g of n)this.#r.push(g);for(const g of t)this.#r.push(g);n.length=0,t.length=0}}if(xt=null,r.length>0){var s=oi.ensure();for(const g of r)(g.f&Bt)===0&&s.schedule(g,tn)}if(ws=null,Ta=null,this.merge_requests.size>0){const g=Array.from(this.merge_requests,gm).filter(v=>v!==this&&v.linked&&!v.is_fork).sort((v,m)=>v.id-m.id);if(this.merge_requests.clear(),g.length>0){this.#u(n),this.#u(t);for(var a=this,o=g.length;o--;){var c=g[o];c!==a&&(c.#S(a),a=c)}return a}}if(this.#v()){this.#u(n),this.#u(t);for(const g of this.#a)il(g);return r.length>0?xt:null}const l=this.#x();if(l)return this.#u(n),this.#u(t),l.#S(this),l;this.#T(!0),this.#E(this.#t);var u=Aa,f=wr;try{Aa=!0;var h=Yu(n);Yu(t,h)}finally{Aa=u,wr=f}this.#i?.resolve();var d=xt;if(this.#e.size===0&&(this.#r.length===0||d!==null)&&this.#g(),d!==null&&Mt!==null)for(const[g,v]of Mt.reverted_values)d.previous.get(g)?.wv!==v.wv&&Mt.reverted_values.delete(g);return d}#_(e){}#p(e,t,n){e.f^=Bt;for(var r=e.first;r!==null;){var s=r.f,a=(s&(ln|ri))!==0,o=a&&(s&Bt)!==0,c=o||(s&(Wt|_a))!==0||this.#h(r);if(!c&&r.fn!==null){a?r.f^=Bt:(s&Zi)!==0?t.push(r):hl(r)&&Ls(r);var l=r.first;if(l!==null){r=l;continue}}for(;r!==null;){var u=r.next;if(u!==null){r=u;break}r=r.parent}}}#x(){for(var e=this.prev;e!==null;e=e.prev)if(!e.is_fork&&this.#b(e))return e;return null}#b(e){for(const t of this.current.keys())if(e.current.has(t))return!0;return!1}#S(e){for(const n of e.merge_requests)this.merge_requests.add(n);e.merge_requests.clear();for(const[n,r]of e.current){if(!this.previous.has(n)){const s=e.previous.get(n);s&&this.previous.set(n,s)}this.current.set(n,r)}for(const[n,r]of e.async_deriveds){const s=this.async_deriveds.get(n);s&&s!==r&&r.promise.then(s.resolve,s.reject),this.async_deriveds.set(n,r)}for(const[n,r]of e.records??[])(n.f&vn)===0&&(this.records?.get(n),(this.records??=new Map).set(n,r),e.records?.delete(n));if(e.async_deriveds.clear(),e.#e.size>0){for(const[n,r]of e.#e)this.#e.set(n,(this.#e.get(n)??0)+r);e.#e.clear()}if(e.#n.length>0){for(const n of e.#n)this.#n.push(n);e.#n.length=0}if(e.#s.size>0){for(const[n,r]of e.#s)this.#m(n,r);e.#s.clear()}const t=()=>e.discard();this.oncommit(t),this.ondiscard(t),e.merged=this,e.#g()}#m(e,t){(t===Lt||this.#s.get(e)!==Lt)&&this.#s.set(e,t)}#u(e){for(var t=0;t<e.length;t+=1){var n=e[t],r=n.f&(Lt|tn);r!==0&&(this.#m(n,n.dv===null?tn:r),xn(n,Bt))}}capture(e,t,n,r=!1,s=null){var a=this.previous.get(e),o=Am(this,e);a===void 0&&(a=o?.previous.get(e),a===void 0&&(e.v!==zt||(e.f&(Ye|wi))===0)&&(a={v:e.v,wv:e.wv,e:(e.f&cn)!==0,assigned:(e.f&_n)!==0}),a!==void 0&&this.previous.set(e,a)),fi?Wu(e):a!==void 0&&(Mt?.reverted_values.set(e,a),Mt?.derived_cache.clear());var c={v:t,wv:n?e.wv:ul(),e:r,assigned:(e.f&Ye)!==0,async:(e.f&wi)!==0};this.current.set(e,c),Aa&&(wr??=new Set).add(e),at?.set(e,c),n&&cl(),Ki?.delete(e),!this.is_fork&&o!==null&&o.previous.set(e,c),!this.is_fork&&!n&&o===null&&bm(e,c),n||(Qi=null,tl=0,this.mark(e,Lt,s),Qi=null)}deactivate(){xt=Ea=at=Ki=jt=null}flush(){var e=ya(this.previous);try{if(this.#c(),el.size>0)for(const t of el)el.delete(t),t.linked&&!t.#f&&t.#c()}finally{Xu=0,$o=null,ws=null,Ta=null,Mt=e.parent,this.deactivate()}}discard(){this.#E(this.#o);for(const e of this.async_deriveds.values())e.reject(Gu);this.#g(),this.#i?.resolve()}#w(){}commit_writes(){}increment(e){}decrement(e){}oncommit(e){this.#t.set(e,Ci?.size?Ci:null)}ondiscard(e){this.#o.set(e,Ci?.size?Ci:null)}#E(e){Ua(()=>{for(const[n,r]of e){if(r===null){n(this);continue}var t=ya();for(const[s,a]of r)t.reverted_values.has(s)&&t.reverted_values.set(s,a);try{n(this)}finally{Mt=t.parent}}}),e.clear()}settled(){return(this.#i??=zp()).promise}static ensure(){if(xt===null){const e=xt=new oi;Ea===null&&!bs&&Ji(()=>{e.started||e.flush()})}return xt}activate(){xt=this,jt=this,nl!==this.id&&(nl=null);{at=Ki=null;return}}get_record(e){for(var t=this.records?.get(e),n=this.folded.length;t===void 0&&n--;)t=this.folded[n].records?.get(e);return t}mark(e,t,n=null){var r=e.reactions;if(r!==null){var s=r.length;if(tl+=s,tl>1e5&&Qi===null&&(Qi=new Set),Qi!==null){if(Qi.has(e))return;Qi.add(e)}for(var a=0;a<s;a++){var o=r[a],c=o.f,l=(c&Lt)===0;if((c&Ye)!==0){l&&xn(o,t);var u=o;Ki?.delete(u),this.mark(u,tn,n)}else if(l){var f=o;(c&vn)!==0&&li!==null&&(xn(f,t),li.add(f)),n!==null?(xn(f,t),n.push(f)):this.schedule(f,t)}}}}schedule(e,t){if($o=e,jt!==null&&jt!==this&&e!==je){this.#m(e,(e.f&Tr)!==0?t:tn);return}if(Ea!==this&&je===null){if(this.prev!==null||this.next!==null||this.is_fork){this.#m(e,tn);return}t=tn}this.#y(e,t)}#y(e,t){(e.f&Lt)===0&&xn(e,t),this.#r.push(e)}#T(e=!1){var t=this.records;if(t!==null){this.records=null;for(const[r,s]of t)if((r.f&(Ye|kt))===0){var n=(r.f&wi)!==0&&Af(s)&&!Af(r);if(e&&!n&&(If(r,s),(r.f&wi)!==0))for(let a=Ri;a!==null;a=a.next)a!==this&&!a.records?.has(r)&&a.async_deriveds.get(r)?.reject(Gu);cg(r)}}}#R(){}#g(){if(this.linked){var e=this.prev,t=this.next;e===null?Ri=t:e.next=t,t===null?br=e:t.prev=e,this.linked=!1,this.#T()}}}let Sm=null;function Em(i){var e=bs,t=jt!==xt?jt:null;bs=!0;try{for(var n;;){if(pm(),xt===null)return n;xt.flush()}}finally{bs=e,jt=t}}function ym(){try{cm()}catch(i){nr(i,$o)}}var Aa=!1,wr=null;let li=null,Ci=null;function Tm(i){if((i.f&(Zi|si))!==Zi)return!1;for(var e=i.b;e!==null;e=e.parent)if(e.is_pending)return e.defer_effect(i),!0;return!1}function Yu(i,e=null){var t=i.length;if(t===0)return e;for(var n=0;n<t;){var r=i[n++];if((r.f&(kt|Wt))===0&&!xt?.is_skipped(r)&&!Tm(r)&&hl(r)){li=new Set;var s=Ps;if(Ls(r),r.edges===null&&r.first===null&&r.nodes===null&&r.teardown===null&&r.ac===null&&pf(r),li?.size>0){var a=Mt;e!==null&&ya(e);var o=Ci;Ci=new Map(e);try{for(const l of li){if((l.f&(kt|Wt))!==0||xt?.is_skipped(l))continue;const u=[l];let f=l.parent;for(;f!==null;)li.has(f)&&(li.delete(f),u.push(f)),f=f.parent;for(let h=u.length-1;h>=0;h--){const d=u[h];(d.f&(kt|Wt))!==0||xt?.is_skipped(d)||Ls(d)}}}finally{Ci=o,li?.clear(),Mt=a}}if(Ps!==s&&xt!==null&&wr!==null)for(const l of wr){var c=xt.current.get(l);c!==void 0&&c.wv>s&&(e??=new Map).set(l,c)}}wr?.clear()}return li=null,e}function Am(i,e){for(var t=i.next;t!==null&&(t.is_fork||!t.current.has(e));)t=t.next;return t}function bm(i,e){cl(),i.v=e.v,i.wv=e.wv,i.f=e.e?i.f|cn:i.f&~cn,(i.f&Ye)!==0&&(i.f|=_n,Es(i))}function il(i,e=!1){if(!(!e&&(i.f&ln)!==0&&(i.f&Bt)!==0)){xn(i,Bt);for(var t=i.first;t!==null;)il(t,e),t=t.next}}function ba(i,e){var t={f:0,v:i,reactions:null,equals:Uu,rv:0,wv:0};return t}function wt(i,e){const t=ba(i);return Mf(t),t}function wm(i,e=!1,t=!0){const n=ba(i);return e||(n.equals=Ou),n}function wa(i){je!==null&&(!Cn||(je.f&_a)!==0)&&zu()&&(je.f&(Ye|vn|wi|_a))!==0&&(Vn===null||!Vn.has(i))&&hm()}function Nt(i,e,t=!1){return wa(i),Ii(i,e,t)}function Ii(i,e,t=!1){let n=t?Rr(e):e;return rl(i,n,Ta)}function rl(i,e,t=null){var n=i.equals(e)&&(i.f&cn)===0,r=at?.get(i);if(!n||r!==void 0&&(r.e||!i.equals.call(r,e))){var s=oi.ensure();(i.f&(Ye|Lt|_n))===(Ye|Lt)&&Ma(i),s.capture(i,e,n,!1,t),Je!==null&&(Je.f&Bt)!==0&&(Je.f&(ln|ri))===0&&(Mn===null?tg([i]):Mn.push(i))}else fi&&Wu(i);return e}function ju(i){Ii(i,i.v+1)}function sl(i){return(at?.get(i)??i).v}function Zu(i){var e=fi&&i.wv<=Da?Mt?.reverted_values.get(i):void 0;return(e??at?.get(i)??i).v}function Rr(i){if(typeof i!="object"||i===null||Ar in i||Pu in i)return i;const e=Ru(i);if(e!==Op&&e!==Fp)return i;var t=new Map,n=ga(i),r=wt(0),s=rr,a=c=>{if(rr===s)return c();var l=je,u=rr;Gn(null),Sf(s);var f=c();return Gn(l),Sf(u),f};n&&t.set("length",wt(i.length));var o=(c,l)=>a(()=>{var u=l?.writable?l.value:zt,f=wt(u);try{f.v=Rr(u)}catch{}return f});return new Proxy(i,{defineProperty(c,l,u){(!("value"in u)||u.configurable===!1||u.enumerable===!1||u.writable===!1)&&um(),wa(r);var f=t.get(l);return f===void 0?a(()=>{var h=wt(u.value);return t.set(l,h),h}):Ii(f,u.value,!0),!0},deleteProperty(c,l){wa(r);var u=t.get(l);return u===void 0&&l in c&&(u=o(l,ji(c,l)),t.set(l,u)),u!==void 0&&(Ii(u,zt),ju(r)),!0},get(c,l,u){if(l===Ar)return i;var f=t.get(l),h=l in c;if(f===void 0&&(!h||ji(c,l)?.writable)&&(f=a(()=>{var g=Rr(h?c[l]:zt),v=wt(g);return v}),t.set(l,f)),f!==void 0){var d=re(f);return d===zt?void 0:d}return Reflect.get(c,l,u)},getOwnPropertyDescriptor(c,l){this.has?.(c,l);var u=Reflect.getOwnPropertyDescriptor(c,l),f=t.get(l);if(f!==void 0){var h=re(f);if(h===zt)return;if(u&&"value"in u)u.value=h;else return{enumerable:!0,configurable:!0,value:h,writable:!0}}return u},has(c,l){if(l===Ar)return!0;var u=t.get(l),f=u===void 0&&Reflect.has(c,l);if(u!==void 0||(Je!==null||je!==null)&&(!f||ji(c,l)?.writable)){u===void 0&&(u=a(()=>{var d=f?Rr(c[l]):zt,g=wt(d);return g}),t.set(l,u));var h=re(u);return h!==zt}return f},set(c,l,u,f){wa(r);var h=t.get(l),d=l in c;if(n&&l==="length")for(var g=u;g<sl(h);g+=1){var v=t.get(g+"");v===void 0&&g in c&&(v=o(g+"",ji(c,g)),t.set(g+"",v)),v!==void 0&&Ii(v,zt)}var m=ji(c,l);if(h===void 0)(!d||m?.writable)&&(h=o(l,m),Ii(h,Rr(u)),t.set(l,h));else{d=sl(h)!==zt;var p=a(()=>Rr(u));Ii(h,p)}if(m?.set&&m.set.call(f,u),!d){if(n&&typeof l=="string"){var T=t.get("length"),S=Number(l);Number.isInteger(S)&&S>=sl(T)&&Ii(T,S+1)}ju(r)}return!0},ownKeys(c){re(r);var l=Reflect.ownKeys(c).filter(h=>{var d=t.get(h);return d===void 0||Zu(d)!==zt});for(var[u,f]of t)Zu(f)!==zt&&!(u in c)&&l.push(u);return l},setPrototypeOf(){fm()}})}function qu(i){try{if(i!==null&&typeof i=="object"&&Ar in i)return i[Ar]}catch{}return i}function Ju(i,e){return Object.is(qu(i),qu(e))}var Ku,Qu=Fu,$u=Fu;function Rm(){if(Ku===void 0){Ku=window;var i=Element.prototype,e=Node.prototype,t=Text.prototype;Qu=ji(e,"firstChild").get,$u=ji(e,"nextSibling").get,Cu(i)&&(i[Wo]=void 0,i[Du]=null,i[Xo]=void 0,i.__e=void 0),Cu(t)&&(t[Yo]=void 0)}}function Cm(i){return document.createTextNode(i)}function $i(){return document.createTextNode("")}function Ra(i){return Qu.call(i)}function Rs(i){return $u.call(i)}function pt(i,e){return Ra(i)}function er(i,e=!1){{var t=Ra(i);return Dm(t)&&af(t)===""?Rs(t):t}}function wn(i,e=!1){return Ra(i)}function Rt(i,e=1,t=!1){let n=i;for(;e--;)n=Rs(n);return n}function Im(i){i.textContent=""}function ef(){if(Ci===null)return!1;var i=Je.f;return(i&si)!==0}function tf(i,e,t){return e==null||e===Zo?t?document.createElement(i,{is:t}):document.createElement(i):t?document.createElementNS(e,i,{is:t}):document.createElementNS(e,i)}function Ca(){return document.createDocumentFragment()}function Pm(i=""){return document.createComment(i)}function al(i,e,t=""){if(e.startsWith("xlink:")){i.setAttributeNS("http://www.w3.org/1999/xlink",e,t);return}return i.setAttribute(e,t)}function Dm(i){return i instanceof Comment}function Cr(i){return i.nodeName}function Lm(i){return i.lastChild}function nf(i){return i.parentNode}function ci(i,e){return i.appendChild(e)}function Cs(i,e){i.before(e)}function rf(i){i.remove()}function sf(i,e){return i.removeChild(e)}function Nm(i,e){i.nodeValue=e}function af(i){return i.nodeValue}function of(i,e){i.value=e??""}function Um(i,e){i.checked=e}function Om(i,e){const t=i.value;i.defaultValue=e,i.value=t}function Fm(i,e){const t=i.checked;i.defaultChecked=e,i.checked=t}function Bm(i,e){return i.getAttribute(e)}function tr(i,e){i.removeAttribute(e)}function lf(i,e){return i.hasAttribute(e)}function km(i,e){i.innerHTML=e}function zm(i,e){return document.importNode(i,e)}function Hm(i,e,t,n){i.addEventListener(e,t,n)}function Gm(i,e,t,n){i.removeEventListener(e,t,n)}function Vm(i,e,t,n){i.style.setProperty(e,t,n)}function Wm(i,e){i.style.removeProperty(e)}function Xm(i,e){i.style.cssText=e}function Ym(i,e,t){i.classList.toggle(e,t)}function jm(i){var e=Je;if(e===null)return i;if((e.f&si)===0&&(e.f&Zi)===0)throw i;nr(i,e)}function nr(i,e){if(i===Nu)throw i;if(!(e!==null&&(e.f&kt)!==0)){for(;e!==null;){if((e.f&Go)!==0&&(e.f&(kt|Ms))===0){if((e.f&si)===0)throw i;try{e.b.error(i);return}catch(t){i=t}}e=e.parent}throw i}}function Zm(i){Je===null&&(je===null&&lm(),om()),fi&&am()}function qm(i,e){var t=e.last;t===null?e.last=e.first=i:(t.next=i,i.prev=t,e.last=i)}function ui(i,e){var t=Je;t!==null&&(t.f&Wt)!==0&&(i|=Wt);var n={ctx:Yt,deps:null,dv:null,edges:null,nodes:null,f:i|Lt|Dt,first:null,fn:e,last:null,next:null,parent:t,b:t&&t.b,prev:null,teardown:null,wv:0,ac:null,r:Hn},r=n;if((i&Zi)!==0)ws!==null?ws.push(n):oi.ensure().schedule(n,Lt);else if(e!==null){try{Ls(n)}catch(a){throw Ot(n),a}r.edges===null&&r.teardown===null&&r.nodes===null&&r.first===r.last&&(r.f&Ss)===0&&(r=r.first,(i&vn)!==0&&(i&ai)!==0&&r!==null&&(r.f|=ai))}if(r!==null&&(r.parent=t,t!==null&&qm(r,t),je!==null&&(je.f&Ye)!==0&&(i&ri)===0)){var s=je;(s.effects??=[]).push(r)}return n}function Jm(){return je!==null&&!Cn}function cf(i){const e=ui(Ho,null);return xn(e,Bt),e.teardown=i,e}function Is(i){Zm();var e=Je.f,t=!je&&(e&ln)!==0&&Yt!==null&&!Yt.i;if(t){var n=Yt;(n.e??=[]).push(i)}else return uf(i)}function uf(i){return ui(Zi|Gp,i)}function Km(i){oi.ensure();const e=ui(ri|Ss,i);return(t={})=>new Promise(n=>{t.outro?Pr(e,()=>{Ot(e),n(void 0)}):(Ot(e),n(void 0))})}function Ia(i){return ui(Zi,i)}function ff(i,e=0){return ui(Ho|e,i)}function Ut(i,e=[],t=[],n=[]){Hu(n,e,t,r=>{ui(Ho,()=>{i(...r.map(re))})})}function Ir(i,e=0){var t=ui(vn|e,i);return t}function hf(i,e=0){var t=ui(Iu|e,i);return t}function Rn(i){return ui(ln|Ss,i)}function df(i){var e=i.teardown;if(e!==null){const t=fi,n=Da,r=Mt,s=je;_f(!0),Gn(null);try{e.call(null)}catch(a){nr(a,i.parent)}finally{_f(t,n),Qo(r),Gn(s)}}}function ol(i,e=!1){var t=i.first;for(i.first=i.last=null;t!==null;){var n=t.next;(t.f&ri)!==0?t.parent=null:Ot(t,e),t=n}}function Qm(i){for(var e=i.first;e!==null;){var t=e.next;(e.f&ln)===0&&Ot(e),e=t}}function Ot(i,e=!0){var t=!1;(e||(i.f&Hp)!==0)&&i.nodes!==null&&i.nodes.end!==null&&($m(i.nodes.start,i.nodes.end),t=!0),i.f|=Ms,ol(i,e&&!t),dl(i);var n=i.nodes&&i.nodes.t;if(n!==null)for(const s of n)s.stop();df(i),i.f^=Ms,i.f|=kt;var r=i.parent;r!==null&&r.first!==null&&pf(i),i.next=i.prev=i.teardown=i.ctx=i.deps=i.dv=i.edges=i.fn=i.nodes=i.ac=i.b=i.r=null}function $m(i,e){for(;i!==null;){var t=i===e?null:Rs(i);rf(i),i=t}}function pf(i){var e=i.parent,t=i.prev,n=i.next;t!==null&&(t.next=n),n!==null&&(n.prev=t),e!==null&&(e.first===i&&(e.first=n),e.last===i&&(e.last=t))}function Pr(i,e,t=!0){var n=[];i.f|=Vo,mf(i,n,!0);var r=()=>{t&&Ot(i),e&&e()},s=n.length;if(s>0){var a=Mt,o=()=>{if(!--s){var l=Mt;try{a&&(a.derived_cache.clear(),Qo(a)),r()}finally{a&&Qo(l)}}};for(var c of n)c.out(o)}else r()}function mf(i,e,t){if((i.f&Wt)===0){i.f^=Wt;var n=i.nodes&&i.nodes.t;if(n!==null)for(const o of n)(o.is_global||t)&&e.push(o);for(var r=i.first;r!==null;){var s=r.next;if((r.f&ri)===0){var a=(r.f&ai)!==0||(r.f&ln)!==0&&(i.f&vn)!==0;mf(r,e,a?t:!1)}r=s}}}function Pa(i){i.f&=~Vo,gf(i,!0)}function gf(i,e){if((i.f&Vo)===0&&(i.f&Wt)!==0){i.f^=Wt;var t=Bu;((i.f&Bt)===0||t)&&oi.ensure().schedule(i,tn);for(var n=i.first;n!==null;){var r=n.next,s=(n.f&ai)!==0||(n.f&ln)!==0;gf(n,s?e:!1),n=r}var a=i.nodes&&i.nodes.t;if(a!==null)for(const o of a)(o.is_global||e)&&o.in()}}function vf(i,e){if(i.nodes)for(var t=i.nodes.start,n=i.nodes.end;t!==null;){var r=t===n?null:Rs(t);ci(e,t),t=r}}function eg(i,e){if(e){const t=document.body;i.autofocus=!0,Ji(()=>{document.activeElement===t&&i.focus()})}}function ll(i){var e=je,t=Je;Gn(null),Pi(null);try{return i()}finally{Gn(e),Pi(t)}}let fi=!1,Da=0;function _f(i,e=Ps){fi=i,Da=e}let xf={v:void 0,wv:0,e:!1,assigned:!1},je=null,Cn=!1;function Gn(i){je=i}let Je=null;function Pi(i){Je=i}let Vn=null;function Mf(i){je!==null&&((je.f&Tr)!==0||(je.f&Ye)!==0)&&(Vn??=new Set).add(i)}let St=null,un=0,Dr=null,Mn=null;function tg(i){Mn=i}let Ps=1,ir=0,rr=ir;function Sf(i){rr=i}let Wn=0,Sn=null,Ds=0;function cl(){Wn!==0&&(Sn?.clear(),Ds++)}function ng(){Wn=0,Sn=null}function ig(i){if(Sn!==null){var e=Sn.get(i);if(e&&e.entry.wv===e.wv)return e.entry}}function rg(i,e,t){Sn!==null&&t===Ds&&Sn.set(i,{entry:e,wv:e.wv})}function ul(i=!1){return i||cl(),++Ps}function Ef(i){return at===null?(As(i),i.wv):(i.f&Ye)!==0?Sa(i).wv:(at.get(i)??i).wv}function La(i,e){if(i!==null){Wn!==0&&at!==null&&(Wn+=e.length,Wn>1e5&&(Sn??=new Map));for(var t=0;t<e.length;t++)if(Ef(i[t])!==e[t])return!1}return!0}function fl(i,e,t=null){if(i!==null)for(var n=0;n<i.length;n++){var r=i[n];if((r.f&Ye)===0){if(Ef(r)>e)return!0;continue}var s=r;if(at===null?As(r):s=Sa(r),s.wv>e){var a=s===r?(r.f&_n)!==0:!("dv"in s);if(a)return!0;if(t===null)t=new Set;else if(t.has(s))continue;if(fl(s.deps,e,t))return!0;t.add(s)}}return!1}function yf(i){return(i.f&(vn|wi))!==0&&jt?.get_record(i)||i}function hl(i){var e=i.f;if((e&(Lt|tn))===0)return!1;if((e&_n)!==0){if(fl(i.deps,i.wv))return!0}else{if((e&Lt)!==0)return!0;var t=yf(i),n=t.deps,r=t.dv;if(r===null)return!0;if(at===null){var s=Wn!==0,a=Ds;if(s&&(Wn+=r.length,Wn>1e5&&(Sn??=new Map,(e&Dt)===0&&Sn.get(i)===null)))return!1;for(var o=0,c=r.length;o<c;o++){var l=n[o];if(As(l),l.wv!==r[o])return!0}s&&(e&(Dt|Ye))===Ye&&a===Ds&&Sn?.set(i,null)}else if(!La(n,r))return!0}return(e&Dt)!==0&&xn(i,Bt),!1}function Tf(i,e,t){var n=i.reactions;if(n!==null&&!(Vn!==null&&Vn.has(i)))for(var r=0;r<n.length;r++){var s=n[r];if((s.f&Ye)!==0){var a=s;if(t??=new Set,t.has(a))continue;t.add(a),Tf(a,e,t)}else if(e===s){var o=xt;o.schedule(e,t===void 0?Lt:tn)}}}let Lr=null;function Af({deps:i,dv:e}){return e===null||e.some((t,n)=>i[n].wv!==t)}function sg(i){return(i&wi)===0&&(i&(vn|si))!==(vn|si)?!1:jt!==null&&jt===xt}function bf(i){var e=St,t=un,n=Dr,r=Mn,s=je,a=Vn,o=Yt,c=Cn,l=rr,u=i.f;St=null,un=0,Dr=null,Mn=null,je=(u&(ln|ri))===0?i:null,Vn=null,xa(i.ctx),Cn=!1,rr=++ir;var f=Lr;Lr=null;try{i.f|=Tr;var h=i.fn,d=h();if(i.f|=si,wf(i,u,d,!1),zu()&&Mn!==null&&!Cn&&(St!==null||un>0)&&(i.f&(Ye|tn|Lt))===0)for(var g=0;g<Mn.length;g++)Tf(Mn[g],i);if(s!==null&&s!==i){if(ir++,s.deps!==null)for(let m=0;m<t;m+=1)s.deps[m].rv=ir;if(e!==null)for(const m of e)m.rv=ir;Mn!==null&&(r===null?r=Mn:r.push(...Mn))}return d}catch(m){var v=m;try{v=jm(m)}finally{wf(i,u,v,v===m)}return v}finally{Lr?.signal,i.f^=Tr,St=e,un=t,Dr=n,Mn=r,je=s,Vn=a,xa(o),Cn=c,rr=l,Lr=f}}function wf(i,e,t,n){var r=i.deps,s=un+(St===null?0:St.length),a=i.dv;if((i.f&kt)===0){if((e&Ye)!==0&&fi){for(var o=0,c=0;c<s;c++){var l=c<un?r[c]:St[c-un];o=Math.max(o,Of(l))}xf={v:t,wv:o,e:n,assigned:(e&_n)!==0};return}if((e&Ye)!==0&&at===null&&Ri!==null&&Ri.next!==null&&Cf(i,e),St===null&&at===null&&a!==null&&s===r?.length&&i.edges===r&&(e&(vn|wi))===0){for(var u=0;u<s;u++)a[u]=r[u].wv;a.length!==s&&(a.length=s),(e&Ye)!==0&&Rf(i,t,n);return}ag(i,e,s,t,n)}}function Rf(i,e,t){var n=i.f&~_n;(t||(n&cn)!==0||!i.equals(e))&&(i.v=e,i.wv=ul(!0),n=t?n|cn:n&~cn),i.f=n,Es(i)}function ag(i,e,t,n,r){var s=sg(e);if(at!==null&&(e&Ye)!==0){var a=at.get(i);a!==void 0&&a.wv!==i.wv&&(s=!0)}var o=i.deps,c=o;(St!==null||un!==o?.length)&&(c=un===0?St:o.slice(0,un).concat(St??[]));for(var l=!s&&at===null&&i.dv!==null?i.dv:[],u=0;u<t;u++){var f=c[u];l[u]=og(f),at!==null&&(e&Ye)!==0&&(l[u]!==f.wv||(f.f&(Ye|Bt))===Ye)&&(s=!0)}l.length!==t&&(l.length=t),!s&&at!==null&&(e&Ye)!==0&&Cf(i,e);var h=s||Pf(i),d=Jm()&&(i.f&Dt)!==0,g=i.edges;if(s&&g!==null){if(St!==null){i.edges=g=g.slice();for(f of St)yr.call(g,f)||(g.push(f),d&&(f.reactions??=[]).push(i))}}else if(!h&&g===o){if(g!==null)for(u=un;u<g.length;u++)Na(i,g[u]);if(d&&St!==null)for(f of St)(f.reactions??=[]).push(i);i.edges=c}else{var v=new Set(c);if(h)for(var m=Ri;m!==null;m=m.next)for(f of m.records?.get(i)?.deps??[])v.add(f);var p=h?Array.from(v):c;for(f of g??[])v.delete(f)||Na(i,f);if(d)for(f of v)(f.reactions??=[]).push(i);i.edges=p}if(s){var T=jt;(T.records??=new Map).set(i,(e&Ye)!==0?{deps:c,dv:l,v:n,e:r,wv:lg(i,T,n,r),ac:Lr}:{deps:c,dv:l,ac:Lr})}else i.deps=c,i.dv=l,(e&Ye)!==0&&(Rf(i,n,r),jt?.records?.delete(i))}function Cf(i,e){var t=i.dv;if(!(t===null||t.length===0||(e&_n)!==0))for(var n,r=Ri;r!==null;r=r.next)r!==jt&&!r.records?.has(i)&&(n??={deps:i.deps,dv:t.slice(),v:i.v,wv:i.wv,e:(e&cn)!==0},(r.records??=new Map).set(i,n))}function og(i){if(at===null)return i.wv;if((i.f&Ye)!==0){var e=Ki,t=e.get(i);return t!==void 0?t.wv:Dr?.get(i)??-1}return(at.get(i)??i).wv}function lg(i,e,t,n){if(!n){var r=e.get_record(i);if(r!==void 0&&!r.e&&i.equals.call(r,t))return r.wv;if((i.f&cn)===0&&i.equals(t))return i.wv}return ul(!0)}function If(i,e){if(i.deps=e.deps,i.dv=(i.f&Ye)!==0?e.dv.slice():e.dv,(i.f&Ye)!==0){var t=i;t.v=e.v,t.wv=e.wv,t.f=(e.e?t.f|cn:t.f&~cn)&~_n,Es(t)}i.ac=e.ac??null,e.ac=null}function Pf(i){for(var e=Ri;e!==null;e=e.next)if(e.records?.has(i))return!0;return!1}function cg(i){var e=i.edges,t=i.deps;if(!(e===t||Pf(i))){for(var n of e)(t===null||!yr.call(t,n))&&Na(i,n);i.edges=t}}function Df(i,e){var t=i.reactions??=[];yr.call(t,e)||t.push(e)}function Na(i,e){let t=e.reactions;if(t!==null){var n=Np.call(t,i);if(n!==-1){var r=t.length-1;r===0?t=e.reactions=null:(t[n]=t[r],t.pop())}}if(t===null&&(e.f&Ye)!==0&&(St===null||!yr.call(St,e))){var s=e;(s.f&Dt)!==0&&(s.f^=Dt,Ki?.delete(s)),s.v!==zt&&Es(s),xm(s),dl(s)}}function dl(i){var e=i.edges;if(e!==null)for(var t=0;t<e.length;t++)Na(i,e[t])}function Ls(i){var e=i.f;if((e&kt)===0){xn(i,Bt);var t=Je;Je=i;try{(e&(vn|Iu))!==0?Qm(i):ol(i),df(i);var n=bf(i);i.teardown=typeof n=="function"?n:null,i.wv=Ps;var r}finally{Je=t}}}async function Lf(){await Promise.resolve(),Em()}function re(i){var e=i.f,t=(e&Ye)!==0,n=!1,r=null;if(je!==null&&!Cn){var s=Je!==null&&(Je.f&kt)!==0;if(!s&&(Vn===null||!Vn.has(i))){n=t&&(i.f&Dt)===0&&(je.f&Dt)!==0;var a=je.deps;if((je.f&Tr)!==0)i.rv<ir&&(i.rv=ir,St===null&&a!==null&&a[un]===i?un++:St===null?St=[i]:St.push(i));else{r=je;var o=je.edges;(o===null||!yr.call(o,i))&&(je.edges=o===null?[i]:[...o,i]),Df(i,je)}}}if(fi){var c=Uf(i);if(c!==void 0){if(c.e)throw c.v;return c.v}}var l;if(t){var u=i,f=(u.f&si)===0;if(n&&(u.f|=Dt),(e&Dt)===0&&!f&&Wn===0){Wn=1;try{at===null?As(u):l=Sa(u)}finally{ng()}}else at===null?As(u):l=Sa(u);if(l!==void 0&&(u.f&Dt)===0&&je!==null&&!Cn&&(je.f&Tr)!==0){var h=(Dr??=new Map).get(u);Dr.set(u,h===void 0||h===l.wv?l.wv:-1)}n&&!f&&(Vu(u),Nf(u))}else at!==null&&(l=at.get(i));if(r!==null&&ug(r,i,l===void 0?i.wv:l.wv),l!==void 0&&l!==i){if(l.e)throw l.v;return l.v}if((i.f&cn)!==0)throw i.v;return i.v}function ug(i,e,t){var n=yf(i),r=n.deps;n.dv!==null&&(r===null||!yr.call(r,e))&&(n.deps=r===null?[e]:[...r,e],n.dv.push(t))}function Nf(i){if(i.f|=Dt,i.edges!==null)for(const e of i.edges)Df(e,i),(e.f&Ye)!==0&&(e.f&Dt)===0&&(Vu(e),Nf(e))}function Uf(i){var e=i.wv>Da?void 0:Mt?.reverted_values.get(i);if((i.f&Ye)===0)return e;var t=i,n=(Mt??ya()).derived_cache,r=n.get(t);if(r!==void 0)return r;var s=e??at?.get(t),a=s===void 0?(t.f&_n)!==0:s.assigned,o=s===void 0&&!a?t.dv:null,c=t.deps??[],l=a||o!==null,u=o?.length??c.length;s??={v:t.v,wv:t.wv,e:(t.f&cn)!==0,assigned:(t.f&_n)!==0};for(var f=0;l&&f<u;f++){var h=Of(c[f]);l=o===null?h<=s.wv:h===o[f]}return l?r=s:(Ma(t),r=xf,s.wv<r.wv&&!s.e&&!r.e&&t.equals.call(s,r.v)&&(r.wv=s.wv)),n.set(t,r),r}function Of(i){return(Uf(i)??at?.get(i)??i).wv}function Ua(i){var e=Cn;try{return Cn=!0,i()}finally{Cn=e}}function fg(i){return i.endsWith("capture")&&i!=="gotpointercapture"&&i!=="lostpointercapture"}const hg=["beforeinput","click","change","dblclick","contextmenu","focusin","focusout","input","keydown","keyup","mousedown","mousemove","mouseout","mouseover","mouseup","pointerdown","pointermove","pointerout","pointerover","pointerup","touchend","touchmove","touchstart"];function dg(i){return hg.includes(i)}const pg={formnovalidate:"formNoValidate",ismap:"isMap",nomodule:"noModule",playsinline:"playsInline",readonly:"readOnly",defaultvalue:"defaultValue",defaultchecked:"defaultChecked",srcobject:"srcObject",novalidate:"noValidate",allowfullscreen:"allowFullscreen",disablepictureinpicture:"disablePictureInPicture",disableremoteplayback:"disableRemotePlayback"};function mg(i){return i=i.toLowerCase(),pg[i]??i}const gg=["touchstart","touchmove"];function vg(i){return gg.includes(i)}const Ns=Symbol("events"),Oa=Symbol("propagation stopped at"),Ff=new Set,pl=new Set;function _g(i,e,t,n={}){function r(...s){var a=s[0];if(n.capture||vl.call(e,a),n.capture||a[Oa]!==e)return ll(()=>t?.call(this,a))}return Hm(e,i,r,n),r}function xg(i,e,t){(e[Ns]??={})[i]=t}function Mg(i){for(var e=0;e<i.length;e++)Ff.add(i[e]);for(var t of pl)t(i)}const Fa=new Map;function Sg(i){var e=new Set,t=n=>{for(var r=0;r<n.length;r++){var s=n[r];if(!e.has(s)){e.add(s);var a=vg(s);for(const l of[i,document]){var o=Fa.get(l);o===void 0&&(o=new Map,Fa.set(l,o));var c=o.get(s);c===void 0?(l.addEventListener(s,vl,{passive:a}),o.set(s,1)):o.set(s,c+1)}}}};return t(va(Ff)),pl.add(t),()=>{for(var n of e)for(const a of[i,document]){var r=Fa.get(a),s=r.get(n);--s==0?(a.removeEventListener(n,vl),r.delete(n),r.size===0&&Fa.delete(a)):r.set(n,s)}pl.delete(t)}}let ml=null,gl=!1;function vl(i){var e=this,t=i.cancelBubble;if(!(t&&i[Oa]===e)){t||delete i[Oa];var n=e.ownerDocument,r=i.type,s=i.composedPath?.()||[],a=s[0]||i.target;ml=i,gl||(gl=!0,setTimeout(()=>{gl=!1,ml=null}));var o=0,c=ml===i&&i[Ns];if(c){var l=s.indexOf(c);if(l!==-1&&(e===document||e===window)){i[Ns]=e;return}var u=s.indexOf(e);if(u===-1)return;l<=u&&(o=l)}if(a=s[o]||i.target,a!==e){wu(i,"currentTarget",{configurable:!0,get(){return a||n}});var f=je,h=Je;Gn(null),Pi(null);try{for(var d,g=[];a!==null&&a!==e;){try{var v=a[Ns]?.[r];v!=null&&(!a.disabled||i.target===a)&&v.call(a,i)}catch(m){d?g.push(m):d=m}if(i.cancelBubble){t||(i[Oa]=e);break}o++,a=o<s.length?s[o]:null}if(d){for(let m of g)queueMicrotask(()=>{throw m});throw d}}finally{a=null,i[Ns]=e,delete i.currentTarget,Gn(f),Pi(h)}}}}const Eg=globalThis?.window?.trustedTypes&&globalThis.window.trustedTypes.createPolicy("svelte-trusted-html",{createHTML:i=>i});function yg(i){return Eg?.createHTML(i)??i}function Tg(i){var e=tf("template");return km(e,yg(i.replaceAll("<!>","<!---->"))),e.content}function Ba(i,e){var t=Je;t.nodes===null&&(t.nodes={start:i,end:e,a:null,t:null})}function Ct(i,e){var t,n=!i.startsWith("<!>");return()=>{t===void 0&&(t=Tg(n?i:"<!>"+i),t=Ra(t));var r=zm(t,!0);return Ba(r,r),r}}function Bf(i=""){{var e=Cm(i+"");return Ba(e,e),e}}function sr(){var i=Ca(),e=Pm(""),t=$i();return ci(i,e),ci(i,t),Ba(e,t),i}function qe(i,e){i!==null&&Cs(i,e)}var Ag=ai|Ss;let _l=!1;function bg(i,e,t,n){_l=!0,new kf(i,e,t,n)}class kf{parent;is_pending=!1;transform_error;#t;#o=null;#e;#n;#i;#s=null;#r=null;#a=null;#l=null;local_pending_count=0;#A=!1;#f=[];effect_pending=null;effect_pending_subscriber=null;constructor(e,t,n,r){this.#t=e,this.#e=t,this.#n=s=>{var a=Je;a.b=this,a.f|=Go,n(s)},this.parent=Je.b,this.transform_error=r??this.parent?.transform_error??(s=>s),this.#i=Ir(()=>{this.#_()},Ag)}#v(){try{this.#s=Rn(()=>this.#n(this.#t))}catch(e){this.error(e)}}#h(e){const t=this.#e.failed,{reset:n,invoke_onerror:r}=this.#d(e);Ji(r),t&&(this.#a=Rn(()=>{t(this.#t,()=>e,()=>n)}))}#d(e){var t=!1,n=!1;const r=()=>{if(!this.#c()){if(t){tm();return}t=!0,n&&dm(),this.#a!==null&&Pr(this.#a,()=>{this.#a=null}),this.#p(()=>{this.#_()})}};return{reset:r,invoke_onerror:()=>{if(!this.#c())try{n=!0,this.#e.onerror?.(e,r),n=!1}catch(a){nr(a,this.#i&&this.#i.parent)}}}}#c(){return(this.#i.f&(kt|Ms))!==0}#M(){this.#e.pending}#_(){try{this.local_pending_count=0,this.#s=Rn(()=>{this.#n(this.#t)});const n=Bu?this.#e.pending:void 0;var e=oi.ensure(),t;n&&this.is_ready(e)}catch(n){this.error(n)}}defer_effect(e){this.#f.push(e)}#p(e){var t=Je,n=je,r=Yt;Pi(this.#i),Gn(this.#i),xa(this.#i.ctx);try{return oi.ensure(),e()}finally{Pi(t),Gn(n),xa(r)}}is_ready(e){return e.is_boundary_ready(this.#s)}reveal(){this.is_pending=!1,this.#r&&Pr(this.#r,()=>{this.#r=null}),this.#l&&(Cs(this.#t,this.#l),this.#l=null)}queue_effects(e){for(const t of this.#f)xn(t,Lt),e.push(t);this.#f.length=0}update_effect_pending(e){}error(e){if(e===Nu||!_l||!this.#e.onerror&&!this.#e.failed)throw e;this.#x(e)}#x(e){if(!_l)return;this.#s&&(Ot(this.#s),this.#s=null),this.#r&&(Ot(this.#r),this.#r=null),this.#a&&(Ot(this.#a),this.#a=null);let t=this.#e.failed;const n=r=>{if(this.#c())return;const{reset:s,invoke_onerror:a}=this.#d(r);a(),t&&!this.#c()&&(this.#a=this.#p(()=>{try{return Rn(()=>{var o=Je;o.b=this,o.f|=Go,t(this.#t,()=>r,()=>s)})}catch(o){return nr(o,this.#i.parent),null}}))};Ji(()=>{if(!this.#c()){var r;try{r=this.transform_error(e)}catch(s){nr(s,this.#i&&this.#i.parent);return}r!==null&&typeof r=="object"&&typeof r.then=="function"?r.then(n,s=>nr(s,this.#i&&this.#i.parent)):n(r)}})}}let ka=!0;function za(i){ka=i}function fn(i,e){var t=e==null?"":typeof e=="object"?`${e}`:e;t!==(i[Yo]??=af(i))&&(i[Yo]=t,Nm(i,`${t}`))}function wg(i,e){return Rg(i,e)}function Rg(i,e){return Cg(i,e)}function Cg(i,{target:e,anchor:t,props:n={},events:r,context:s,intro:a=!0,transformError:o,renderer:c}){var l=void 0,u=Km(()=>{var f=t??ci(e,$i());new kf(f,{pending:()=>{}},d=>{ys({});var g=Yt;s&&(g.c=s),r&&(n.$$events=r),ka=a,l=i(d,n)||Jo(),ka=!0,Ts()},o);var h=c?null:Sg(e);return()=>{if(h?.(),f!==t){var d=nf(f);d&&sf(d,f)}}});return Ig.set(l,u),l}let Ig=new WeakMap;class Ha{anchor;#t=new Map;#o=new Map;#e=new Map;#n=new Set;#i=!0;#s=null;constructor(e,t=!0){this.anchor=e,this.#i=t,this.#s=Hn}#r=e=>{if(this.#t.has(e)){var t=this.#t.get(e),n=this.#o.get(t);if(n)Pa(n),this.#n.delete(t);else{var r=this.#e.get(t);r&&(Pa(r.effect),this.#o.set(t,r.effect),this.#e.delete(t),rf(Lm(r.fragment)),Cs(this.anchor,r.fragment),n=r.effect,n.f&=~Xt)}this.#a(e);for(const[s,a]of this.#o){if(s===t||this.#n.has(s))continue;const o=()=>{if(Array.from(this.#t.values()).includes(s)){var l=Ca();vf(a,l),ci(l,$i()),this.#e.set(s,{effect:a,fragment:l})}else Ot(a);this.#n.delete(s),this.#o.delete(s)};this.#i||!n?(this.#n.add(s),Pr(a,o,!1)):o()}}};#a=e=>{for(const n of this.#t.keys())(n===e||!n.linked)&&this.#t.delete(n);const t=Array.from(this.#t.values());for(const[n,r]of this.#e)t.includes(n)||(Ot(r.effect),this.#e.delete(n))};ensure(e,t){var n=xt,r=ef();if(t&&!this.#o.has(e)&&!this.#e.has(e))if(r){var s=Ca(),a=$i();ci(s,a);var o=Rn(()=>t(a));o.f|=Xt,n.unskip_new_effect(o),this.#e.set(e,{effect:o,fragment:s})}else this.#o.set(e,Rn(()=>t(this.anchor)));if(this.#t.set(n,e),r){for(const[c,l]of this.#o)c===e?n.unskip_effect(l):n.skip_effect(l);for(const[c,l]of this.#e)c===e?n.unskip_effect(l.effect):n.skip_effect(l.effect);n.oncommit(this.#r),n.ondiscard(this.#a)}else this.#r(n)}}function Di(i,e,t=!1){var n=new Ha(i),r=t?ai:0;function s(a,o){n.ensure(a,o)}Ir(()=>{var a=!1;e((o,c=0)=>{a=!0,s(c,o)}),a||s(-1,null)},r)}const Pg=Symbol("NaN");function zf(i,e,t){var n=new Ha(i);Ir(()=>{var r=e();r!==r&&(r=Pg),n.ensure(r,t)})}function Hf(i){var e,t,n="";if(typeof i=="string"||typeof i=="number")n+=i;else if(typeof i=="object")if(Array.isArray(i)){var r=i.length;for(e=0;e<r;e++)i[e]&&(t=Hf(i[e]))&&(n&&(n+=" "),n+=t)}else for(t in i)i[t]&&(n&&(n+=" "),n+=t);return n}function Dg(){for(var i,e,t=0,n="",r=arguments.length;t<r;t++)(i=arguments[t])&&(e=Hf(i))&&(n&&(n+=" "),n+=e);return n}function Lg(i){return typeof i=="object"?Dg(i):i??""}const Gf=[...` 	
\r\f \v\uFEFF`];function Ng(i,e,t){var n=i==null?"":""+i;if(e&&(n=n?n+" "+e:e),t){for(var r of Object.keys(t))if(t[r])n=n?n+" "+r:r;else if(n.length)for(var s=r.length,a=0;(a=n.indexOf(r,a))>=0;){var o=a+s;(a===0||Gf.includes(n[a-1]))&&(o===n.length||Gf.includes(n[o]))?n=(a===0?"":n.substring(0,a))+n.substring(o+1):a=o}}return n===""?null:n}function Vf(i,e=!1){var t=e?" !important;":";",n="";for(var r of Object.keys(i)){var s=i[r];s!=null&&s!==""&&(n+=" "+r+": "+s+t)}return n}function xl(i){return i[0]!=="-"||i[1]!=="-"?i.toLowerCase():i}function Ug(i,e){if(e){var t="",n,r;if(Array.isArray(e)?(n=e[0],r=e[1]):n=e,i){i=String(i).replaceAll(/\/\*.*?\*\//g,"").trim();var s=!1,a=0,o=!1,c=[];n&&c.push(...Object.keys(n).map(xl)),r&&c.push(...Object.keys(r).map(xl));var l=0,u=-1;const v=i.length;for(var f=0;f<v;f++){var h=i[f];if(o?h==="/"&&i[f-1]==="*"&&(o=!1):s?s===h&&(s=!1):h==="/"&&i[f+1]==="*"?o=!0:h==='"'||h==="'"?s=h:h==="("?a++:h===")"&&a--,!o&&s===!1&&a===0){if(h===":"&&u===-1)u=f;else if(h===";"||f===v-1){if(u!==-1){var d=xl(i.substring(l,u).trim());if(!c.includes(d)){h!==";"&&f++;var g=i.substring(l,f).trim();t+=" "+g+";"}}l=f+1,u=-1}}}}return n&&(t+=Vf(n)),r&&(t+=Vf(r,!0)),t=t.trim(),t===""?null:t}return i==null?null:String(i)}function Og(i,e){return e}function Fg(i,e,t){for(var n=[],r=e.length,s,a=0;a<r;a++){let u=e[a];Pr(u,()=>{if(s){if(s.pending.delete(u),s.done.add(u),s.pending.size===0){var f=i.outrogroups;Ml(i,va(s.done)),f.delete(s),f.size===0&&(i.outrogroups=null)}}else n.push(u)},!1)}if(n.length===r){var o=t!==null&&i.pending.size===0;if(o){var c=t,l=nf(c);Im(l),ci(l,c),i.items.clear()}Ml(i,e,!o)}else{s={pending:new Set(e),done:new Set(n)};for(const u of n)s.pending.delete(u);(i.outrogroups??=new Set).add(s)}}function Wf(i){var e=new Set;for(const t of i.pending.values())for(const n of t)e.add(i.items.get(n).e);return e}function Ml(i,e,t=!0){for(var n=i.pending.size>0?Wf(i):void 0,r=0;r<e.length;r++){var s=e[r];if(n?.has(s)){s.f|=Xt;const a=Ca();vf(s,a),s!==i.effect.last&&(In(i,s.prev,s.next),In(i,i.effect.last,s),In(i,s,null))}else Ot(e[r],t)}}function Bg(i,e){if(i.outrogroups!==null){for(const t of i.outrogroups)if(t.pending.has(e)||t.done.has(e))return!0}return!1}var Xf=new WeakMap,Yf={};function jf(){var i=Xf.get(Yf);if(i)return i;var e=$i();return Xf.set(Yf,e),e}function Xn(i,e,t,n,r,s=null){var a=i,o=new Map,c=(e&Lu)!==0;if(c){var l=i;a=ci(l,$i())}var u=null,f=vm(()=>{var S=t();return ga(S)?S:S==null?[]:va(S)}),h=new Map,d=!0;function g(S){if((T.effect.f&kt)===0){T.pending.delete(S);var x=re(f);T.fallback=u,kg(T,x,a,e,n),u!==null&&(x.length===0?(u.f&Xt)===0?Pa(u):(u.f^=Xt,Os(u,null,a)):Pr(u,()=>{u=null})),m()}}function v(S){T.pending.delete(S),(T.effect.f&kt)===0&&m()}function m(){for(var S,x=T.effect.last;x!==null;){var w=x.prev;if((x.f&ln)!==0&&x!==u){if((x.f&Xt)===0)break;S??=Wf(T),!S.has(x)&&!Bg(T,x)&&Ot(x)}x=w}}var p=Ir(()=>{for(var S=re(f),x=S.length,w=new Set,A=xt,R=ef(),L=0;L<x;L+=1){var E=S[L],y=n(E,L),P=d?null:o.get(y);P?(P.v&&rl(P.v,E),P.i&&rl(P.i,L),R&&A.unskip_effect(P.e)):(P=zg(o,d?a:jf(),E,y,L,r,e,t),d||(P.e.f|=Xt,R&&A.unskip_new_effect(P.e)),o.set(y,P)),w.add(y)}if(x===0&&s&&!u&&(d?u=Rn(()=>s(a)):(u=Rn(()=>s(jf())),u.f|=Xt,R&&A.unskip_new_effect(u))),R&&u!==null&&(x===0?A.unskip_effect(u):A.skip_effect(u)),x>w.size&&sm(),!d)if(h.set(A,w),R){for(const[G,U]of o)w.has(G)||A.skip_effect(U.e);A.oncommit(g),A.ondiscard(v)}else g(A);re(f)}),T={effect:p,flags:e,items:o,pending:h,outrogroups:null,fallback:u};d=!1}function Us(i){for(;i!==null&&(i.f&ln)===0;)i=i.next;return i}function kg(i,e,t,n,r){var s=(n&Yp)!==0,a=e.length,o=i.items,c=Us(i.effect.first),l,u=null,f,h=[],d=[],g,v,m,p;if(s)for(p=0;p<a;p+=1)g=e[p],v=r(g,p),m=o.get(v).e,(m.f&Xt)===0&&(m.nodes?.a?.measure(),(f??=new Set).add(m));for(p=0;p<a;p+=1){if(g=e[p],v=r(g,p),m=o.get(v).e,i.outrogroups!==null)for(const P of i.outrogroups)P.pending.delete(m),P.done.delete(m);if((m.f&Wt)!==0&&(Pa(m),s&&(m.nodes?.a?.unfix(),(f??=new Set).delete(m))),(m.f&Xt)!==0)if(m.f^=Xt,m===c)Os(m,null,t);else{var T=u?u.next:c;m===i.effect.last&&(i.effect.last=m.prev),m.prev&&(m.prev.next=m.next),m.next&&(m.next.prev=m.prev),In(i,u,m),In(i,m,T),Os(m,T,t),u=m,h=[],d=[],c=Us(u.next);continue}if(m!==c){if(l!==void 0&&l.has(m)){if(h.length<d.length){var S=d[0],x;u=S.prev;var w=h[0],A=h[h.length-1];for(x=0;x<h.length;x+=1)Os(h[x],S,t);for(x=0;x<d.length;x+=1)l.delete(d[x]);In(i,w.prev,A.next),In(i,u,w),In(i,A,S),c=S,u=A,p-=1,h=[],d=[]}else l.delete(m),Os(m,c,t),In(i,m.prev,m.next),In(i,m,u===null?i.effect.first:u.next),In(i,u,m),u=m;continue}for(h=[],d=[];c!==null&&c!==m;)(l??=new Set).add(c),d.push(c),c=Us(c.next);if(c===null)continue}(m.f&Xt)===0&&h.push(m),u=m,c=Us(m.next)}if(i.outrogroups!==null){for(const P of i.outrogroups)P.pending.size===0&&(Ml(i,va(P.done)),i.outrogroups?.delete(P));i.outrogroups.size===0&&(i.outrogroups=null)}if(c!==null||l!==void 0){var R=[];if(l!==void 0)for(m of l)(m.f&Wt)===0&&R.push(m);for(;c!==null;)(c.f&Wt)===0&&c!==i.fallback&&R.push(c),c=Us(c.next);var L=R.length;if(L>0){var E=(n&Lu)!==0&&a===0?t:null;if(s){for(p=0;p<L;p+=1){var y=R[p].nodes?.a;y?.measure(),y?.capture_size()}for(p=0;p<L;p+=1)R[p].nodes?.a?.set_position();for(p=0;p<L;p+=1)R[p].nodes?.a?.set_transform()}Fg(i,R,E)}}s&&Ji(()=>{if(f!==void 0)for(m of f)m.nodes?.a?.apply()})}function zg(i,e,t,n,r,s,a,o){var c=(a&Wp)!==0?(a&jp)===0?wm(t,!1,!1):ba(t):null,l=(a&Xp)!==0?ba(r):null;return{v:c,i:l,e:Rn(()=>(s(e,c??t,l??r,o),()=>{i.delete(n)}))}}function Os(i,e,t){if(i.nodes)for(var n=i.nodes.start,r=i.nodes.end,s=e&&(e.f&Xt)===0?e.nodes.start:t;n!==null;){var a=Rs(n);if(Cs(s,n),n===r)return;n=a}}function In(i,e,t){e===null?i.effect.first=t:e.next=t,t===null?i.effect.last=e:t.prev=e}function Hg(i,e,...t){var n=new Ha(i);Ir(()=>{const r=e()??null;n.ensure(r,r&&(s=>r(s,...t)))},ai)}const Gg=()=>performance.now(),Yn={tick:i=>requestAnimationFrame(i),now:()=>Gg(),tasks:new Set};function Zf(){const i=Yn.now();Yn.tasks.forEach(e=>{e.c(i)||(Yn.tasks.delete(e),e.f())}),Yn.tasks.size!==0&&Yn.tick(Zf)}function qf(i){let e;return Yn.tasks.size===0&&Yn.tick(Zf),{promise:new Promise(t=>{Yn.tasks.add(e={c:i,f:t})}),abort(){Yn.tasks.delete(e)}}}function Ga(i,e){ll(()=>{i.dispatchEvent(new CustomEvent(e))})}function Vg(i){if(i==="float")return"cssFloat";if(i==="offset")return"cssOffset";if(i.startsWith("--"))return i;const e=i.split("-");return e.length===1?e[0]:e[0]+e.slice(1).map(t=>t[0].toUpperCase()+t.slice(1)).join("")}function Sl(i){const e={},t=i.split(";");for(const n of t){const[r,s]=n.split(":");if(!r||s===void 0)break;const a=Vg(r.trim());e[a]=s.trim()}return e}const Wg=i=>i;let Jf=null;function Kf(i){Jf=i}function Fs(i,e,t){var n=Jf??Je,r=n.nodes,s,a,o,c=null,l="",u="";r.a??={element:i,measure(){s=this.element.getBoundingClientRect()},apply(){if(o?.abort(),a=this.element.getBoundingClientRect(),s.left!==a.left||s.right!==a.right||s.top!==a.top||s.bottom!==a.bottom){const f=e()(this.element,{from:s,to:a},t?.());o=Va(this.element,f,void 0,1,()=>{},()=>{o?.abort(),o=void 0})}},capture_size(){if(c=null,!this.element.getAnimations().length){var{position:f,width:h,height:d}=getComputedStyle(this.element);if(!(f==="absolute"||f==="fixed")){var g=this.element.style;c={position:g.position,width:g.width,height:g.height,transform:g.transform},l=h,u=d}}},set_position(){if(c!==null){var f=this.element.style;f.position="absolute",f.width=l,f.height=u}},set_transform(){if(c!==null){var f=this.element.getBoundingClientRect();if(s.left!==f.left||s.top!==f.top){var h=this.element.style,d=`translate(${s.left-f.left}px, ${s.top-f.top}px)`;h.transform=h.transform?`${h.transform} ${d}`:d}}},unfix(){if(c){var f=this.element.style;f.position=c.position,f.width=c.width,f.height=c.height,f.transform=c.transform}}},r.a.element=i}function Et(i,e,t,n){var r=(i&Zp)!==0,s=(i&qp)!==0,a=r&&s,o=(i&Jp)!==0,c=a?"both":r?"in":"out",l,u=e.inert,f=e.style.overflow,h,d;function g(){return ll(()=>l??=t()(e,n?.()??{},{direction:c}))}var v={is_global:o,in(){if(e.inert=u,!r){d?.abort(),d?.reset?.();return}s||h?.abort(),h=Va(e,g(),d,1,()=>{Ga(e,"introstart")},()=>{Ga(e,"introend"),h?.abort(),h=l=void 0,e.style.overflow=f})},out(S){if(!s){S?.(),l=void 0;return}e.inert=!0,d=Va(e,g(),h,0,()=>{Ga(e,"outrostart")},()=>{Ga(e,"outroend"),S?.()})},stop:()=>{h?.abort(),d?.abort()}},m=Je;if((m.nodes.t??=[]).push(v),r&&ka){var p=o;if(!p){for(var T=m.parent;T&&(T.f&ai)!==0;)for(;(T=T.parent)&&(T.f&vn)===0;);p=!T||(T.f&si)!==0}p&&Ia(()=>{Ua(()=>v.in())})}}function Va(i,e,t,n,r,s){var a=n===1,o=!1;if(Bp(e)){var c;return Ji(()=>{if(!o){var T=e({direction:a?"in":"out"});c=Va(i,T,t,n,r,s)}}),{abort:()=>{o=!0,c?.abort()},deactivate:()=>c?.deactivate(),reset:()=>c?.reset(),t:()=>c?.t()??1-n}}t?.deactivate();const{delay:l=0,duration:u=0,css:f,tick:h,easing:d=Wg}=e??{};var g,v=()=>1-n;function m(){v=()=>n,h?.(n,1-n),s()}function p(){r();var T=t?.t()??1-n;t?.abort();var S=n-T,x=u*Math.abs(S);if(!x){if(f&&!a){var w=Sl(f(n,1-n));g=i.animate([w],{duration:0,fill:"forwards"})}m();return}var A=[],R=!1;if(f)for(var L=Math.ceil(x/16.666666666666668),E=0;E<=L;E+=1){var y=T+S*d(E/L),P=Sl(f(y,1-y));A.push(P),R||=P.overflow==="hidden"}R&&(i.style.overflow="hidden"),v=()=>{var G=g.currentTime;return T+S*d(G/x)},h&&qf(()=>{if(g.playState!=="running")return!1;var G=v();return h(G,1-G),!0}),g=i.animate(A,{duration:x,fill:"forwards"}),g.onfinish=m}return!u&&!l?p():Ji(()=>{if(!o){var T=[];if(a&&t===void 0&&(h&&h(0,1),f)){var S=Sl(f(0,1));T.push(S,S)}g=i.animate(T,{duration:l,fill:"forwards"}),g.onfinish=()=>{g.cancel(),p()}}}),{abort:()=>{o=!0,g&&(g.cancel(),g.effect=null,g.onfinish=zo)},deactivate:()=>{s=zo},reset:()=>{n===0&&h?.(1,0)},t:()=>v()}}function Xg(i,e,t,n,r,s){var a=null,o=i,c=Je,l=new Ha(o,!1);Ir(()=>{const u=e()||null;var f=u==="svg"?Kp:void 0;if(u===null){l.ensure(null,null),za(!0);return}return l.ensure(u,h=>{if(u){var d=nm;if(a=tf(u,f),Ba(a,a),n){var g=null,v=ci(a,$i());Kf(c),n(a,v),g&&sf(a,g),Kf(null)}Je.nodes.end=a,d||Cs(h,a)}}),za(!0),()=>{u&&za(!1)}},ai),cf(()=>{za(!0)})}function Yg(i,e){var t=void 0,n;hf(()=>{t!==(t=e())&&(n&&(Ot(n),n=null),t&&(n=Rn(()=>{Ia(()=>t(i))})))})}function Zt(i,e,t,n,r,s){var a=i[Wo];if(a!==t||a===void 0||qo){var o=Ng(t,n,s);o==null?tr(i,"class"):e?i.className=o:al(i,"class",o),i[Wo]=t}else if(s&&r!==s)for(var c in s){var l=!!s[c];(r==null||l!==!!r[c])&&Ym(i,c,l)}return s}function El(i,e={},t,n){for(var r in t){var s=t[r];e[r]!==s&&(t[r]==null?Wm(i,r):Vm(i,r,s,n))}}function Pn(i,e,t,n){var r=i[Xo];if(r!==e||qo){var s=Ug(e,n);s==null?tr(i,"style"):Xm(i,s),i[Xo]=e}else n&&(Array.isArray(n)?(El(i,t?.[0],n[0]),El(i,t?.[1],n[1],"important")):El(i,t,n));return n}function Qf(i,e){e?lf(i,"selected")||al(i,"selected",""):tr(i,"selected")}function $f(i,e){var t=!("__defaultValue"in i);!t&&i.__defaultValue===e||(i.__defaultValue=e,eh(i,!t||"__value"in i))}function eh(i,e){var t=i.__defaultValue,n=i.multiple,r=n?t??[]:null;if(!(n&&!ga(r))){var s=i.selectedIndex,a=e&&n?new Set(i.selectedOptions):null;for(var o of i.options){var c=Tl(o);Qf(o,n?r.includes(c):Ju(c,t))}if(e)if(a!==null)for(o of i.options){var l=a.has(o);o.selected!==l&&(o.selected=l)}else i.selectedIndex!==s&&(i.selectedIndex=s)}}function yl(i,e,t=!1){if(i.multiple){if(e==null)return;if(!ga(e))return em();for(var n of i.options)n.selected=e.includes(Tl(n));return}for(n of i.options){var r=Tl(n);if(Ju(r,e)){n.selected=!0;return}}(!t||e!==void 0)&&(i.selectedIndex=-1)}function jg(i){var e=new MutationObserver(t=>{t.every(Zg)||("__defaultValue"in i&&eh(i,!1),"__value"in i&&yl(i,i.__value))});e.observe(i,{childList:!0,subtree:!0,attributes:!0,attributeFilter:["value"]}),cf(()=>{e.disconnect()})}function Tl(i){return"__value"in i?i.__value:i.value}function Zg(i){if(i.target.closest("selectedcontent")!==null)return!0;if(i.type==="childList"){var e=[...i.addedNodes,...i.removedNodes];return e.length>0&&e.every(t=>t.nodeName==="SELECTEDCONTENT")}return!1}const Bs=Symbol("class"),ks=Symbol("style"),th=Symbol("is custom element"),nh=Symbol("is html"),qg=jo?"input":"INPUT",Jg=jo?"option":"OPTION",ih=jo?"select":"SELECT";function Nr(i,e,t,n){var r=rh(i),s=r[e];s!==(r[e]=t)&&(t==null?tr(i,e):typeof t!="string"&&ah(i).has(e)?i[e]=t:al(i,e,t))}function Kg(i,e,t,n,r=!1,s=!1){var a=rh(i),o=a[th],c=!a[nh],l=e||{},u=Cr(i)===Jg,f=Cr(i)===ih;for(var h in e)!(h in t)&&h[0]+h[1]!=="$$"&&(t[h]=null);t.class?t.class=Lg(t.class):(n||t[Bs])&&(t.class=null),t[ks]&&(t.style??=null);var d=ah(i);if(Hn==null&&Cr(i)===qg&&"type"in t&&("value"in t||"__value"in t)){var g=t.type;(g!==l.type||g===void 0&&i.hasAttribute("type"))&&(l.type=g,Nr(i,"type",g,s))}for(const w in t){let A=t[w];if(u&&w==="value"&&A==null){i.value=i.__value="",l[w]=A;continue}if(w==="class"){var v=Hn==null&&i.namespaceURI===Zo;Zt(i,v,A,n,e?.[Bs],t[Bs]),l[w]=A,l[Bs]=t[Bs];continue}if(w==="style"){Pn(i,A,e?.[ks],t[ks]),l[w]=A,l[ks]=t[ks];continue}var m=l[w];if(!(A===m&&!(A===void 0&&lf(i,w)))){l[w]=A;var p=w[0]+w[1];if(p!=="$$"&&!(p!=="on"&&w.length>2&&p.toLowerCase()==="on"))if(p==="on"){const R={},L="$$"+w;let E=w.slice(2);var T=Hn==null&&dg(E);if(fg(E)&&(E=E.slice(0,-7),R.capture=!0),!T&&m){if(A!=null)continue;Gm(i,E,l[L],R),l[L]=null}if(T)xg(E,i,A),Mg([E]);else if(A!=null){let y=function(...P){l[w].apply(this,P)};l[L]=_g(E,i,y,R)}}else if(w==="style")Nr(i,w,A);else if(w==="autofocus")Hn==null&&eg(i,!!A);else if(!o&&(w==="__value"||w==="value"&&A!=null))i.__value=A,(m==null||Hn!=null||typeof A!="string"||i.value!==A)&&of(i,A);else if(w==="selected"&&u)Qf(i,A);else{var S=w;c||(S=mg(S));var x=S==="defaultValue"||S==="defaultChecked";if(f&&S==="defaultValue")continue;if(A==null&&!o&&!x)if(a[w]=null,(S==="value"||S==="checked")&&Hn==null){let R=i;const L=e===void 0;if(S==="value"){let E=R.defaultValue;tr(R,S),Om(R,E),of(R,R.__value=L?E:null)}else{let E=R.defaultChecked;tr(R,S),Fm(R,E),Um(R,L?E:!1)}}else tr(i,w),S==="value"&&(i.__value=null);else x&&Hn!=null||(x||(o||typeof A!="string")&&d.has(S)?(i[S]=A,S in a&&(a[S]=zt)):(Hn!=null||typeof A!="function")&&Nr(i,S,A,s))}}}return l}function Qg(i,e,t=[],n=[],r=[],s,a=!1,o=!1){Hu(r,t,n,c=>{var l=void 0,u={},f=Cr(i)===ih,h=!1;if(hf(()=>{var g=e(...c.map(re)),v=Kg(i,l,g,s,a,o);if(h&&f){var m=i;"defaultValue"in g&&$f(m,g.defaultValue),"value"in g&&yl(m,g.value)}for(let T of Object.getOwnPropertySymbols(u))g[T]||Ot(u[T]);for(let T of Object.getOwnPropertySymbols(g)){var p=g[T];T.description===Qp&&(!l||p!==l[T])&&(u[T]&&Ot(u[T]),u[T]=Rn(()=>Yg(i,()=>p))),v[T]=p}l=v}),f){var d=i;Ia(()=>{var g=l;"defaultValue"in g&&$f(d,g.defaultValue),yl(d,g.value,!0),jg(d)})}h=!0})}function rh(i){return i[Du]??={[th]:Cr(i).includes("-"),[nh]:i.namespaceURI===Zo}}var sh=new Map;function ah(i){var e=Bm(i,"is"),t=e||Cr(i),n=sh.get(t);if(n)return n;n=new Set,(!customElements||!(e||t.includes("-"))||customElements.get(e||t.toLowerCase()))&&sh.set(t,n);for(var r,s=i,a=Element.prototype;a!==s;){r=Up(s);for(var o in r)r[o].set&&o!=="innerHTML"&&o!=="textContent"&&o!=="innerText"&&n.add(o);s=Ru(s)}return n}function Al(i,e){return i===e||i?.[Ar]===e}function ar(i=Jo(),e,t,n){var r=Yt.r,s=Je;return Ia(()=>{var a,o;return ff(()=>{a=o,o=[],Ua(()=>{Al(t(...o),i)||(e(i,...o),a&&Al(t(...a),i)&&e(null,...a))})}),()=>{let c=s;for(;c!==r&&c.parent!==null&&c.parent.f&Ms;)c=c.parent;const l=()=>{o&&Al(t(...o),i)&&e(null,...o)},u=c.teardown;c.teardown=()=>{l(),u?.()}}}),i}function nn(i,e,t,n){var r=n,s=!0,a=()=>(s&&(s=!1,r=n),r),o;o=i[e],o===void 0&&n!==void 0&&(o=a());var c;return c=()=>{var l=i[e];return l===void 0?a():(s=!0,l)},c}function oh(i){Yt===null&&rm(),Is(()=>{const e=Ua(i);if(typeof e=="function")return e})}Rm();const $g="5";typeof window<"u"&&((globalThis.__svelte??={}).v??=new Set).add($g);const bl=new Set,ev=typeof window.mta<"u";function zs(i){ev&&window.mta.triggerEvent("webuiMessageSent",JSON.stringify(i))}function tv(i){return bl.add(i),()=>bl.delete(i)}function nv(i){for(const e of i)for(const t of bl)t(e)}window.webui={receive:i=>nv(typeof i=="string"?JSON.parse(i):i)};let iv=0;function lh(i){iv++<5&&zs({t:"error",text:i.slice(0,300)})}window.addEventListener("error",i=>lh(`${i.message} @ ${i.filename?.split("/").pop()}:${i.lineno}`)),window.addEventListener("unhandledrejection",i=>lh(`rejected: ${String(i.reason)}`));async function rv(){const i=!!window.matchMedia?.("(prefers-reduced-motion: reduce)").matches;zs({t:"ready",agent:navigator.userAgent,reducedMotion:i})}const sv="data:image/webp;base64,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";function ch(i){return Object.prototype.toString.call(i)==="[object Date]"}function av(i){return i}function wl(i,e){if(i===e||i!==i)return()=>i;const t=typeof i;if(t!==typeof e||Array.isArray(i)!==Array.isArray(e))throw new Error("Cannot interpolate values of different type");if(Array.isArray(i)){const n=e.map((r,s)=>wl(i[s],r));return r=>n.map(s=>s(r))}if(t==="object"){if(!i||!e)throw new Error("Object cannot be null");if(ch(i)&&ch(e)){const s=i.getTime(),o=e.getTime()-s;return c=>new Date(s+c*o)}const n=Object.keys(e),r={};return n.forEach(s=>{r[s]=wl(i[s],e[s])}),s=>{const a={};return n.forEach(o=>{a[o]=r[o](s)}),a}}if(t==="number"){const n=e-i;return r=>i+r*n}return()=>e}class Rl{#t;#o;#e;#n=null;constructor(e,t={}){this.#t=wt(e),this.#o=wt(e),this.#e=t}static of(e,t){const n=new Rl(e(),t);return ff(()=>{n.set(e())}),n}set(e,t){Nt(this.#o,e);let{delay:n=0,duration:r=400,easing:s=av,interpolate:a=wl}={...this.#e,...t};if(r===0)return this.#n?.abort(),Nt(this.#t,e),Promise.resolve();const o=Yn.now()+n;let c,l=!1,u=this.#n;return this.#n=qf(f=>{if(f<o)return!0;if(!l){l=!0;const d=this.#t.v;c=a(d,e),typeof r=="function"&&(r=r(d,e)),u?.abort(),u=null}const h=f-o;return h>r?(Nt(this.#t,e),!1):(Nt(this.#t,c(s(h/r))),!0)}),this.#n.promise}get current(){return re(this.#t)}get target(){return re(this.#o)}set target(e){this.set(e)}}let Wa=null;function Ur(){if(Wa)return Wa;const i=getComputedStyle(document.documentElement),e=(t,n)=>parseFloat(i.getPropertyValue(t))||n;return Wa={lay:e("--motion-lay",120),hide:e("--motion-hide",110),reduced:!!window.matchMedia?.("(prefers-reduced-motion: reduce)").matches},Wa}function ov(i,e,t,n){const r=(s,a,o)=>3*s*o*(1-o)**2+3*a*o*o*(1-o)+o**3;return s=>{let a=0,o=1,c=s;for(let l=0;l<20;l++)c=(a+o)/2,r(i,t,c)<s?a=c:o=c;return r(e,n,c)}}let Xa=null;function Or(){if(Xa)return Xa;const i=getComputedStyle(document.documentElement),e=(t,n)=>parseFloat(i.getPropertyValue(t))||n;return Xa={inMs:e("--motion-hud-in",260),outMs:e("--motion-hud-out",200),moveMs:e("--motion-hud-move",240),fillMs:e("--motion-hud-fill",300),ease:uh},Xa}const uh=ov(.22,1,.36,1);function lv(){return Ur().reduced?0:Or().fillMs}function Cl(i){const e=i,t=e.parentElement&&parseFloat(getComputedStyle(e.parentElement).rowGap)||0,n=e.previousElementSibling?"marginTop":e.nextElementSibling?"marginBottom":"";return{height:e.offsetHeight,gap:t,side:n}}const Il=(i,e,t)=>`height: ${(i.height*e).toFixed(2)}px; ${i.side==="marginTop"?"margin-top":"margin-bottom"}: ${(-i.gap*t).toFixed(2)}px;`;function Li(i){const{reduced:e}=Ur();if(e)return{duration:100,css:s=>`opacity: ${s}`};const{inMs:t,ease:n}=Or(),r=Cl(i);return{duration:t,easing:n,css:(s,a)=>`${r.side?Il(r,s,a):""} opacity: ${Math.min(1,s*2.5)}; transform: scale(${1+.03*a}) rotate(${.5*a}deg);`}}function jn(i){const{reduced:e}=Ur();if(e)return{duration:100,css:s=>`opacity: ${s}`};const{outMs:t,ease:n}=Or(),r=Cl(i);return{duration:t,easing:n,css:(s,a)=>`${r.side?Il(r,s,a):""} opacity: ${s*s}; transform: scale(${1+.02*a});`}}function cv(i){const{reduced:e}=Ur();if(e)return{duration:100,css:r=>`opacity: ${r}`};const{inMs:t,ease:n}=Or();return{duration:t,easing:n,css:(r,s)=>`opacity: ${Math.min(1,r*2)}; transform: translateY(${(.25*s).toFixed(3)}rem)`}}function fh(i){const{reduced:e}=Ur();if(e)return{duration:100,css:s=>`opacity: ${s}`};const{inMs:t,ease:n}=Or(),r=Cl(i);return{duration:t,easing:n,css:(s,a)=>`${r.side?Il(r,s,a):""} opacity: ${Math.min(1,s*3)}; transform: scale(${1+.14*a});`}}function Hs(i,{from:e,to:t}){const{reduced:n}=Ur(),r=e.left-t.left,s=e.top-t.top;if(n||!r&&!s)return{duration:0};const{moveMs:a,ease:o}=Or();return{duration:a,easing:o,css:(c,l)=>`transform: translate(${(r*l).toFixed(2)}px, ${(s*l).toFixed(2)}px)`}}var uv=Ct("<i></i>"),fv=Ct('<b class="svelte-1ehhibx"> </b>'),hv=Ct('<p><span class="svelte-1ehhibx"> </span> <span class="cells svelte-1ehhibx"></span> <!></p>');function hh(i,e){ys(e,!0);let t=nn(e,"text",3,""),n=nn(e,"wide",3,!1),r=nn(e,"fine",3,!1),s=nn(e,"small",3,!1),a=nn(e,"smooth",3,!1),o=nn(e,"class",3,""),c=nn(e,"style",3,"");const l=new Rl(0,{easing:uh});Is(()=>{const S=Math.max(0,Math.min(100,Number(e.value)||0));a()?l.set(S,{duration:lv()}):l.set(S,{duration:0})});const u=Ht(()=>a()?l.current:Math.max(0,Math.min(100,Number(e.value)||0))),f=Ht(()=>{const S=re(u)/10,x=r()?Math.floor(S):Math.round(S);return Array.from({length:10},(w,A)=>A<x?1:r()&&A===x?S-x:0)});var h=hv();let d;var g=pt(h),v=wn(g,!0),m=Rt(g,2);Xn(m,21,()=>re(f),Og,(S,x)=>{var w=uv();let A;Ut(R=>{Pn(w,R),A=Zt(w,1,"svelte-1ehhibx",null,A,{on:re(x)>=1,part:re(x)>0&&re(x)<1})},[()=>re(x)>0&&re(x)<1?`--part: ${re(x).toFixed(2)}`:void 0]),qe(S,w)});var p=Rt(m,2);{var T=S=>{var x=fv(),w=wn(x,!0);Ut(()=>fn(w,t())),qe(S,x)};Di(p,S=>{t()&&S(T)})}Ut(()=>{d=Zt(h,1,`meter ${e.tone??""} ${o()??""}`,"svelte-1ehhibx",d,{wide:n(),small:s(),smooth:a()}),Pn(h,c()),fn(v,e.label)}),qe(i,h),Ts()}const dh={LCTRL:"Ctrl",RCTRL:"Ctrl",CTRL:"Ctrl",LALT:"Alt",RALT:"Alt",ALT:"Alt",LSHIFT:"Shift",RSHIFT:"Shift",SHIFT:"Shift",SPACE:"Space",TAB:"Tab",ENTER:"Enter",RETURN:"Enter",ESCAPE:"Esc",ESC:"Esc",BACKSPACE:"Backspace",CAPSLOCK:"Caps",PGUP:"PgUp",PGDN:"PgDn",HOME:"Home",END:"End",INSERT:"Ins",DELETE:"Del",PAUSE:"Pause",ARROW_U:"↑",ARROW_D:"↓",ARROW_L:"←",ARROW_R:"→"},dv={ADD:"+",SUB:"-",MUL:"*",DIV:"/",DEC:".",ENTER:"Enter"},ph={MOUSE1:"left",MOUSE2:"right",MOUSE3:"middle",MOUSE_WHEEL_UP:"wheel-up",MOUSE_WHEEL_DOWN:"wheel-down"};function pv(i){const e=i.trim().toUpperCase();if(ph[e])return{mouse:ph[e]};if(/^[A-Z0-9]$/.test(e))return{text:e,wide:!1};if(/^F([1-9]|1[0-2])$/.test(e))return{text:e,wide:!1};if(dh[e])return{text:dh[e],wide:e==="SPACE"};const t=/^NUM_?(.+)$/.exec(e);if(t){const n=dv[t[1]]??(/^[0-9+\-*/.]$/.test(t[1])?t[1]:null);if(n)return{text:`Num ${n}`,wide:!1}}return null}function mv(i){return pv(i)??{text:i,wide:i.length>3}}const gv="data:image/webp;base64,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",vv="data:image/webp;base64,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",_v="data:image/webp;base64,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";var mh=Ct('<b class="svelte-3xc5pd"></b>'),xv=Ct('<span><i class="svelte-3xc5pd"></i><!></span>'),Mv=Ct('<kbd class="cap round svelte-3xc5pd"> </kbd>'),Sv=Ct("<kbd> </kbd>");function Ev(i,e){ys(e,!0);const t=Ht(()=>mv(e.name));var n=sr(),r=er(n);{var s=c=>{var l=xv(),u=Rt(pt(l));{var f=d=>{var g=mh();g.textContent="↑",qe(d,g)},h=d=>{var g=mh();g.textContent="↓",qe(d,g)};Di(u,d=>{re(t).mouse==="wheel-up"?d(f):re(t).mouse==="wheel-down"&&d(h,1)})}Ut(()=>{Zt(l,1,`mouse ${re(t).mouse??""}`,"svelte-3xc5pd"),Pn(l,`background-image: url(${_v})`),Nr(l,"title",e.name)}),qe(c,l)},a=c=>{var l=Mv(),u=wn(l,!0);Ut(()=>{Pn(l,`background-image: url(${gv})`),fn(u,re(t).text)}),qe(c,l)},o=c=>{var l=Sv();let u;var f=wn(l,!0);Ut(()=>{u=Zt(l,1,"cap long svelte-3xc5pd",null,u,{wide:re(t).wide}),Pn(l,`border-image-source: url(${vv})`),fn(f,re(t).text)}),qe(c,l)};Di(r,c=>{"mouse"in re(t)?c(s):re(t).text.length<=1?c(a,1):c(o,-1)})}qe(i,n),Ts()}var yv=Ct('<span><span class="paper svelte-1e4r5ws"><i class="svelte-1e4r5ws"></i><!><span class="act svelte-1e4r5ws"> </span></span></span>');function Tv(i,e){let t=nn(e,"class",3,""),n=nn(e,"style",3,"");var r=yv(),s=pt(r),a=Rt(pt(s));Ev(a,{get name(){return e.key}});var o=Rt(a),c=wn(o,!0);Ut(()=>{Zt(r,1,`tag ${t()??""}`,"svelte-1e4r5ws"),Pn(r,n()),fn(c,e.text)}),qe(i,r)}var Av=Ct("<em> </em>");function gh(i,e){let t=nn(e,"class",3,""),n=nn(e,"style",3,"");var r=Av(),s=wn(r,!0);Ut(()=>{Zt(r,1,`stamp ${e.tone??""} ${t()??""}`,"svelte-vetmw1"),Pn(r,n()),fn(s,e.label)}),qe(i,r)}function vh(i,e){let t=nn(e,"tag",3,"h2"),n=nn(e,"class",3,""),r=nn(e,"style",3,"");var s=sr(),a=er(s);Xg(a,t,!1,(o,c)=>{Qg(o,()=>({class:`title ${n()??""}`,style:r()}),void 0,void 0,void 0,"svelte-h6kgu2");var l=sr(),u=er(l);Hg(u,()=>e.children),qe(c,l)}),qe(i,s)}const Pl="180",bv=0,_h=1,wv=2,xh=1,Mh=2,hi=3,di=0,rn=1,Zn=2,Ni=0,Fr=1,Sh=2,Eh=3,yh=4,Rv=5,or=100,Cv=101,Iv=102,Pv=103,Dv=104,Lv=200,Nv=201,Uv=202,Ov=203,Dl=204,Ll=205,Fv=206,Bv=207,kv=208,zv=209,Hv=210,Gv=211,Vv=212,Wv=213,Xv=214,Nl=0,Ul=1,Ol=2,Br=3,Fl=4,Bl=5,kl=6,zl=7,Th=0,Yv=1,jv=2,Ui=0,Zv=1,qv=2,Jv=3,Kv=4,Qv=5,$v=6,e_=7,Ah="attached",t_="detached",bh=300,kr=301,zr=302,Hl=303,Gl=304,Ya=306,Hr=1e3,Oi=1001,ja=1002,qt=1003,wh=1004,Gs=1005,hn=1006,Za=1007,pi=1008,qn=1009,Rh=1010,Ch=1011,Vs=1012,Vl=1013,lr=1014,Dn=1015,Ws=1016,Wl=1017,Xl=1018,Xs=1020,Ih=35902,Ph=35899,Dh=1021,Lh=1022,En=1023,Ys=1026,js=1027,Yl=1028,jl=1029,Nh=1030,Zl=1031,ql=1033,qa=33776,Ja=33777,Ka=33778,Qa=33779,Jl=35840,Kl=35841,Ql=35842,$l=35843,ec=36196,tc=37492,nc=37496,ic=37808,rc=37809,sc=37810,ac=37811,oc=37812,lc=37813,cc=37814,uc=37815,fc=37816,hc=37817,dc=37818,pc=37819,mc=37820,gc=37821,vc=36492,_c=36494,xc=36495,Mc=36283,Sc=36284,Ec=36285,yc=36286,Zs=2300,qs=2301,Tc=2302,Uh=2400,Oh=2401,Fh=2402,n_=2500,i_=0,Bh=1,Ac=2,r_=3200,s_=3201,kh=0,a_=1,Fi="",Ft="srgb",Jt="srgb-linear",$a="linear",rt="srgb",Gr=7680,zh=519,o_=512,l_=513,c_=514,Hh=515,u_=516,f_=517,h_=518,d_=519,bc=35044,Gh="300 es",Jn=2e3,eo=2001;class Vr{addEventListener(e,t){this._listeners===void 0&&(this._listeners={});const n=this._listeners;n[e]===void 0&&(n[e]=[]),n[e].indexOf(t)===-1&&n[e].push(t)}hasEventListener(e,t){const n=this._listeners;return n===void 0?!1:n[e]!==void 0&&n[e].indexOf(t)!==-1}removeEventListener(e,t){const n=this._listeners;if(n===void 0)return;const r=n[e];if(r!==void 0){const s=r.indexOf(t);s!==-1&&r.splice(s,1)}}dispatchEvent(e){const t=this._listeners;if(t===void 0)return;const n=t[e.type];if(n!==void 0){e.target=this;const r=n.slice(0);for(let s=0,a=r.length;s<a;s++)r[s].call(this,e);e.target=null}}}const Gt=["00","01","02","03","04","05","06","07","08","09","0a","0b","0c","0d","0e","0f","10","11","12","13","14","15","16","17","18","19","1a","1b","1c","1d","1e","1f","20","21","22","23","24","25","26","27","28","29","2a","2b","2c","2d","2e","2f","30","31","32","33","34","35","36","37","38","39","3a","3b","3c","3d","3e","3f","40","41","42","43","44","45","46","47","48","49","4a","4b","4c","4d","4e","4f","50","51","52","53","54","55","56","57","58","59","5a","5b","5c","5d","5e","5f","60","61","62","63","64","65","66","67","68","69","6a","6b","6c","6d","6e","6f","70","71","72","73","74","75","76","77","78","79","7a","7b","7c","7d","7e","7f","80","81","82","83","84","85","86","87","88","89","8a","8b","8c","8d","8e","8f","90","91","92","93","94","95","96","97","98","99","9a","9b","9c","9d","9e","9f","a0","a1","a2","a3","a4","a5","a6","a7","a8","a9","aa","ab","ac","ad","ae","af","b0","b1","b2","b3","b4","b5","b6","b7","b8","b9","ba","bb","bc","bd","be","bf","c0","c1","c2","c3","c4","c5","c6","c7","c8","c9","ca","cb","cc","cd","ce","cf","d0","d1","d2","d3","d4","d5","d6","d7","d8","d9","da","db","dc","dd","de","df","e0","e1","e2","e3","e4","e5","e6","e7","e8","e9","ea","eb","ec","ed","ee","ef","f0","f1","f2","f3","f4","f5","f6","f7","f8","f9","fa","fb","fc","fd","fe","ff"];let Vh=1234567;const Js=Math.PI/180,Wr=180/Math.PI;function Ln(){const i=Math.random()*4294967295|0,e=Math.random()*4294967295|0,t=Math.random()*4294967295|0,n=Math.random()*4294967295|0;return(Gt[i&255]+Gt[i>>8&255]+Gt[i>>16&255]+Gt[i>>24&255]+"-"+Gt[e&255]+Gt[e>>8&255]+"-"+Gt[e>>16&15|64]+Gt[e>>24&255]+"-"+Gt[t&63|128]+Gt[t>>8&255]+"-"+Gt[t>>16&255]+Gt[t>>24&255]+Gt[n&255]+Gt[n>>8&255]+Gt[n>>16&255]+Gt[n>>24&255]).toLowerCase()}function ze(i,e,t){return Math.max(e,Math.min(t,i))}function wc(i,e){return(i%e+e)%e}function p_(i,e,t,n,r){return n+(i-e)*(r-n)/(t-e)}function m_(i,e,t){return i!==e?(t-i)/(e-i):0}function Ks(i,e,t){return(1-t)*i+t*e}function g_(i,e,t,n){return Ks(i,e,1-Math.exp(-t*n))}function v_(i,e=1){return e-Math.abs(wc(i,e*2)-e)}function __(i,e,t){return i<=e?0:i>=t?1:(i=(i-e)/(t-e),i*i*(3-2*i))}function x_(i,e,t){return i<=e?0:i>=t?1:(i=(i-e)/(t-e),i*i*i*(i*(i*6-15)+10))}function M_(i,e){return i+Math.floor(Math.random()*(e-i+1))}function S_(i,e){return i+Math.random()*(e-i)}function E_(i){return i*(.5-Math.random())}function y_(i){i!==void 0&&(Vh=i);let e=Vh+=1831565813;return e=Math.imul(e^e>>>15,e|1),e^=e+Math.imul(e^e>>>7,e|61),((e^e>>>14)>>>0)/4294967296}function T_(i){return i*Js}function A_(i){return i*Wr}function b_(i){return(i&i-1)===0&&i!==0}function w_(i){return Math.pow(2,Math.ceil(Math.log(i)/Math.LN2))}function R_(i){return Math.pow(2,Math.floor(Math.log(i)/Math.LN2))}function C_(i,e,t,n,r){const s=Math.cos,a=Math.sin,o=s(t/2),c=a(t/2),l=s((e+n)/2),u=a((e+n)/2),f=s((e-n)/2),h=a((e-n)/2),d=s((n-e)/2),g=a((n-e)/2);switch(r){case"XYX":i.set(o*u,c*f,c*h,o*l);break;case"YZY":i.set(c*h,o*u,c*f,o*l);break;case"ZXZ":i.set(c*f,c*h,o*u,o*l);break;case"XZX":i.set(o*u,c*g,c*d,o*l);break;case"YXY":i.set(c*d,o*u,c*g,o*l);break;case"ZYZ":i.set(c*g,c*d,o*u,o*l);break;default:console.warn("THREE.MathUtils: .setQuaternionFromProperEuler() encountered an unknown order: "+r)}}function Nn(i,e){switch(e.constructor){case Float32Array:return i;case Uint32Array:return i/4294967295;case Uint16Array:return i/65535;case Uint8Array:return i/255;case Int32Array:return Math.max(i/2147483647,-1);case Int16Array:return Math.max(i/32767,-1);case Int8Array:return Math.max(i/127,-1);default:throw new Error("Invalid component type.")}}function et(i,e){switch(e.constructor){case Float32Array:return i;case Uint32Array:return Math.round(i*4294967295);case Uint16Array:return Math.round(i*65535);case Uint8Array:return Math.round(i*255);case Int32Array:return Math.round(i*2147483647);case Int16Array:return Math.round(i*32767);case Int8Array:return Math.round(i*127);default:throw new Error("Invalid component type.")}}const I_={DEG2RAD:Js,RAD2DEG:Wr,generateUUID:Ln,clamp:ze,euclideanModulo:wc,mapLinear:p_,inverseLerp:m_,lerp:Ks,damp:g_,pingpong:v_,smoothstep:__,smootherstep:x_,randInt:M_,randFloat:S_,randFloatSpread:E_,seededRandom:y_,degToRad:T_,radToDeg:A_,isPowerOfTwo:b_,ceilPowerOfTwo:w_,floorPowerOfTwo:R_,setQuaternionFromProperEuler:C_,normalize:et,denormalize:Nn};class Xe{constructor(e=0,t=0){Xe.prototype.isVector2=!0,this.x=e,this.y=t}get width(){return this.x}set width(e){this.x=e}get height(){return this.y}set height(e){this.y=e}set(e,t){return this.x=e,this.y=t,this}setScalar(e){return this.x=e,this.y=e,this}setX(e){return this.x=e,this}setY(e){return this.y=e,this}setComponent(e,t){switch(e){case 0:this.x=t;break;case 1:this.y=t;break;default:throw new Error("index is out of range: "+e)}return this}getComponent(e){switch(e){case 0:return this.x;case 1:return this.y;default:throw new Error("index is out of range: "+e)}}clone(){return new this.constructor(this.x,this.y)}copy(e){return this.x=e.x,this.y=e.y,this}add(e){return this.x+=e.x,this.y+=e.y,this}addScalar(e){return this.x+=e,this.y+=e,this}addVectors(e,t){return this.x=e.x+t.x,this.y=e.y+t.y,this}addScaledVector(e,t){return this.x+=e.x*t,this.y+=e.y*t,this}sub(e){return this.x-=e.x,this.y-=e.y,this}subScalar(e){return this.x-=e,this.y-=e,this}subVectors(e,t){return this.x=e.x-t.x,this.y=e.y-t.y,this}multiply(e){return this.x*=e.x,this.y*=e.y,this}multiplyScalar(e){return this.x*=e,this.y*=e,this}divide(e){return this.x/=e.x,this.y/=e.y,this}divideScalar(e){return this.multiplyScalar(1/e)}applyMatrix3(e){const t=this.x,n=this.y,r=e.elements;return this.x=r[0]*t+r[3]*n+r[6],this.y=r[1]*t+r[4]*n+r[7],this}min(e){return this.x=Math.min(this.x,e.x),this.y=Math.min(this.y,e.y),this}max(e){return this.x=Math.max(this.x,e.x),this.y=Math.max(this.y,e.y),this}clamp(e,t){return this.x=ze(this.x,e.x,t.x),this.y=ze(this.y,e.y,t.y),this}clampScalar(e,t){return this.x=ze(this.x,e,t),this.y=ze(this.y,e,t),this}clampLength(e,t){const n=this.length();return this.divideScalar(n||1).multiplyScalar(ze(n,e,t))}floor(){return this.x=Math.floor(this.x),this.y=Math.floor(this.y),this}ceil(){return this.x=Math.ceil(this.x),this.y=Math.ceil(this.y),this}round(){return this.x=Math.round(this.x),this.y=Math.round(this.y),this}roundToZero(){return this.x=Math.trunc(this.x),this.y=Math.trunc(this.y),this}negate(){return this.x=-this.x,this.y=-this.y,this}dot(e){return this.x*e.x+this.y*e.y}cross(e){return this.x*e.y-this.y*e.x}lengthSq(){return this.x*this.x+this.y*this.y}length(){return Math.sqrt(this.x*this.x+this.y*this.y)}manhattanLength(){return Math.abs(this.x)+Math.abs(this.y)}normalize(){return this.divideScalar(this.length()||1)}angle(){return Math.atan2(-this.y,-this.x)+Math.PI}angleTo(e){const t=Math.sqrt(this.lengthSq()*e.lengthSq());if(t===0)return Math.PI/2;const n=this.dot(e)/t;return Math.acos(ze(n,-1,1))}distanceTo(e){return Math.sqrt(this.distanceToSquared(e))}distanceToSquared(e){const t=this.x-e.x,n=this.y-e.y;return t*t+n*n}manhattanDistanceTo(e){return Math.abs(this.x-e.x)+Math.abs(this.y-e.y)}setLength(e){return this.normalize().multiplyScalar(e)}lerp(e,t){return this.x+=(e.x-this.x)*t,this.y+=(e.y-this.y)*t,this}lerpVectors(e,t,n){return this.x=e.x+(t.x-e.x)*n,this.y=e.y+(t.y-e.y)*n,this}equals(e){return e.x===this.x&&e.y===this.y}fromArray(e,t=0){return this.x=e[t],this.y=e[t+1],this}toArray(e=[],t=0){return e[t]=this.x,e[t+1]=this.y,e}fromBufferAttribute(e,t){return this.x=e.getX(t),this.y=e.getY(t),this}rotateAround(e,t){const n=Math.cos(t),r=Math.sin(t),s=this.x-e.x,a=this.y-e.y;return this.x=s*n-a*r+e.x,this.y=s*r+a*n+e.y,this}random(){return this.x=Math.random(),this.y=Math.random(),this}*[Symbol.iterator](){yield this.x,yield this.y}}class Bi{constructor(e=0,t=0,n=0,r=1){this.isQuaternion=!0,this._x=e,this._y=t,this._z=n,this._w=r}static slerpFlat(e,t,n,r,s,a,o){let c=n[r+0],l=n[r+1],u=n[r+2],f=n[r+3];const h=s[a+0],d=s[a+1],g=s[a+2],v=s[a+3];if(o===0){e[t+0]=c,e[t+1]=l,e[t+2]=u,e[t+3]=f;return}if(o===1){e[t+0]=h,e[t+1]=d,e[t+2]=g,e[t+3]=v;return}if(f!==v||c!==h||l!==d||u!==g){let m=1-o;const p=c*h+l*d+u*g+f*v,T=p>=0?1:-1,S=1-p*p;if(S>Number.EPSILON){const w=Math.sqrt(S),A=Math.atan2(w,p*T);m=Math.sin(m*A)/w,o=Math.sin(o*A)/w}const x=o*T;if(c=c*m+h*x,l=l*m+d*x,u=u*m+g*x,f=f*m+v*x,m===1-o){const w=1/Math.sqrt(c*c+l*l+u*u+f*f);c*=w,l*=w,u*=w,f*=w}}e[t]=c,e[t+1]=l,e[t+2]=u,e[t+3]=f}static multiplyQuaternionsFlat(e,t,n,r,s,a){const o=n[r],c=n[r+1],l=n[r+2],u=n[r+3],f=s[a],h=s[a+1],d=s[a+2],g=s[a+3];return e[t]=o*g+u*f+c*d-l*h,e[t+1]=c*g+u*h+l*f-o*d,e[t+2]=l*g+u*d+o*h-c*f,e[t+3]=u*g-o*f-c*h-l*d,e}get x(){return this._x}set x(e){this._x=e,this._onChangeCallback()}get y(){return this._y}set y(e){this._y=e,this._onChangeCallback()}get z(){return this._z}set z(e){this._z=e,this._onChangeCallback()}get w(){return this._w}set w(e){this._w=e,this._onChangeCallback()}set(e,t,n,r){return this._x=e,this._y=t,this._z=n,this._w=r,this._onChangeCallback(),this}clone(){return new this.constructor(this._x,this._y,this._z,this._w)}copy(e){return this._x=e.x,this._y=e.y,this._z=e.z,this._w=e.w,this._onChangeCallback(),this}setFromEuler(e,t=!0){const n=e._x,r=e._y,s=e._z,a=e._order,o=Math.cos,c=Math.sin,l=o(n/2),u=o(r/2),f=o(s/2),h=c(n/2),d=c(r/2),g=c(s/2);switch(a){case"XYZ":this._x=h*u*f+l*d*g,this._y=l*d*f-h*u*g,this._z=l*u*g+h*d*f,this._w=l*u*f-h*d*g;break;case"YXZ":this._x=h*u*f+l*d*g,this._y=l*d*f-h*u*g,this._z=l*u*g-h*d*f,this._w=l*u*f+h*d*g;break;case"ZXY":this._x=h*u*f-l*d*g,this._y=l*d*f+h*u*g,this._z=l*u*g+h*d*f,this._w=l*u*f-h*d*g;break;case"ZYX":this._x=h*u*f-l*d*g,this._y=l*d*f+h*u*g,this._z=l*u*g-h*d*f,this._w=l*u*f+h*d*g;break;case"YZX":this._x=h*u*f+l*d*g,this._y=l*d*f+h*u*g,this._z=l*u*g-h*d*f,this._w=l*u*f-h*d*g;break;case"XZY":this._x=h*u*f-l*d*g,this._y=l*d*f-h*u*g,this._z=l*u*g+h*d*f,this._w=l*u*f+h*d*g;break;default:console.warn("THREE.Quaternion: .setFromEuler() encountered an unknown order: "+a)}return t===!0&&this._onChangeCallback(),this}setFromAxisAngle(e,t){const n=t/2,r=Math.sin(n);return this._x=e.x*r,this._y=e.y*r,this._z=e.z*r,this._w=Math.cos(n),this._onChangeCallback(),this}setFromRotationMatrix(e){const t=e.elements,n=t[0],r=t[4],s=t[8],a=t[1],o=t[5],c=t[9],l=t[2],u=t[6],f=t[10],h=n+o+f;if(h>0){const d=.5/Math.sqrt(h+1);this._w=.25/d,this._x=(u-c)*d,this._y=(s-l)*d,this._z=(a-r)*d}else if(n>o&&n>f){const d=2*Math.sqrt(1+n-o-f);this._w=(u-c)/d,this._x=.25*d,this._y=(r+a)/d,this._z=(s+l)/d}else if(o>f){const d=2*Math.sqrt(1+o-n-f);this._w=(s-l)/d,this._x=(r+a)/d,this._y=.25*d,this._z=(c+u)/d}else{const d=2*Math.sqrt(1+f-n-o);this._w=(a-r)/d,this._x=(s+l)/d,this._y=(c+u)/d,this._z=.25*d}return this._onChangeCallback(),this}setFromUnitVectors(e,t){let n=e.dot(t)+1;return n<1e-8?(n=0,Math.abs(e.x)>Math.abs(e.z)?(this._x=-e.y,this._y=e.x,this._z=0,this._w=n):(this._x=0,this._y=-e.z,this._z=e.y,this._w=n)):(this._x=e.y*t.z-e.z*t.y,this._y=e.z*t.x-e.x*t.z,this._z=e.x*t.y-e.y*t.x,this._w=n),this.normalize()}angleTo(e){return 2*Math.acos(Math.abs(ze(this.dot(e),-1,1)))}rotateTowards(e,t){const n=this.angleTo(e);if(n===0)return this;const r=Math.min(1,t/n);return this.slerp(e,r),this}identity(){return this.set(0,0,0,1)}invert(){return this.conjugate()}conjugate(){return this._x*=-1,this._y*=-1,this._z*=-1,this._onChangeCallback(),this}dot(e){return this._x*e._x+this._y*e._y+this._z*e._z+this._w*e._w}lengthSq(){return this._x*this._x+this._y*this._y+this._z*this._z+this._w*this._w}length(){return Math.sqrt(this._x*this._x+this._y*this._y+this._z*this._z+this._w*this._w)}normalize(){let e=this.length();return e===0?(this._x=0,this._y=0,this._z=0,this._w=1):(e=1/e,this._x=this._x*e,this._y=this._y*e,this._z=this._z*e,this._w=this._w*e),this._onChangeCallback(),this}multiply(e){return this.multiplyQuaternions(this,e)}premultiply(e){return this.multiplyQuaternions(e,this)}multiplyQuaternions(e,t){const n=e._x,r=e._y,s=e._z,a=e._w,o=t._x,c=t._y,l=t._z,u=t._w;return this._x=n*u+a*o+r*l-s*c,this._y=r*u+a*c+s*o-n*l,this._z=s*u+a*l+n*c-r*o,this._w=a*u-n*o-r*c-s*l,this._onChangeCallback(),this}slerp(e,t){if(t===0)return this;if(t===1)return this.copy(e);const n=this._x,r=this._y,s=this._z,a=this._w;let o=a*e._w+n*e._x+r*e._y+s*e._z;if(o<0?(this._w=-e._w,this._x=-e._x,this._y=-e._y,this._z=-e._z,o=-o):this.copy(e),o>=1)return this._w=a,this._x=n,this._y=r,this._z=s,this;const c=1-o*o;if(c<=Number.EPSILON){const d=1-t;return this._w=d*a+t*this._w,this._x=d*n+t*this._x,this._y=d*r+t*this._y,this._z=d*s+t*this._z,this.normalize(),this}const l=Math.sqrt(c),u=Math.atan2(l,o),f=Math.sin((1-t)*u)/l,h=Math.sin(t*u)/l;return this._w=a*f+this._w*h,this._x=n*f+this._x*h,this._y=r*f+this._y*h,this._z=s*f+this._z*h,this._onChangeCallback(),this}slerpQuaternions(e,t,n){return this.copy(e).slerp(t,n)}random(){const e=2*Math.PI*Math.random(),t=2*Math.PI*Math.random(),n=Math.random(),r=Math.sqrt(1-n),s=Math.sqrt(n);return this.set(r*Math.sin(e),r*Math.cos(e),s*Math.sin(t),s*Math.cos(t))}equals(e){return e._x===this._x&&e._y===this._y&&e._z===this._z&&e._w===this._w}fromArray(e,t=0){return this._x=e[t],this._y=e[t+1],this._z=e[t+2],this._w=e[t+3],this._onChangeCallback(),this}toArray(e=[],t=0){return e[t]=this._x,e[t+1]=this._y,e[t+2]=this._z,e[t+3]=this._w,e}fromBufferAttribute(e,t){return this._x=e.getX(t),this._y=e.getY(t),this._z=e.getZ(t),this._w=e.getW(t),this._onChangeCallback(),this}toJSON(){return this.toArray()}_onChange(e){return this._onChangeCallback=e,this}_onChangeCallback(){}*[Symbol.iterator](){yield this._x,yield this._y,yield this._z,yield this._w}}class N{constructor(e=0,t=0,n=0){N.prototype.isVector3=!0,this.x=e,this.y=t,this.z=n}set(e,t,n){return n===void 0&&(n=this.z),this.x=e,this.y=t,this.z=n,this}setScalar(e){return this.x=e,this.y=e,this.z=e,this}setX(e){return this.x=e,this}setY(e){return this.y=e,this}setZ(e){return this.z=e,this}setComponent(e,t){switch(e){case 0:this.x=t;break;case 1:this.y=t;break;case 2:this.z=t;break;default:throw new Error("index is out of range: "+e)}return this}getComponent(e){switch(e){case 0:return this.x;case 1:return this.y;case 2:return this.z;default:throw new Error("index is out of range: "+e)}}clone(){return new this.constructor(this.x,this.y,this.z)}copy(e){return this.x=e.x,this.y=e.y,this.z=e.z,this}add(e){return this.x+=e.x,this.y+=e.y,this.z+=e.z,this}addScalar(e){return this.x+=e,this.y+=e,this.z+=e,this}addVectors(e,t){return this.x=e.x+t.x,this.y=e.y+t.y,this.z=e.z+t.z,this}addScaledVector(e,t){return this.x+=e.x*t,this.y+=e.y*t,this.z+=e.z*t,this}sub(e){return this.x-=e.x,this.y-=e.y,this.z-=e.z,this}subScalar(e){return this.x-=e,this.y-=e,this.z-=e,this}subVectors(e,t){return this.x=e.x-t.x,this.y=e.y-t.y,this.z=e.z-t.z,this}multiply(e){return this.x*=e.x,this.y*=e.y,this.z*=e.z,this}multiplyScalar(e){return this.x*=e,this.y*=e,this.z*=e,this}multiplyVectors(e,t){return this.x=e.x*t.x,this.y=e.y*t.y,this.z=e.z*t.z,this}applyEuler(e){return this.applyQuaternion(Wh.setFromEuler(e))}applyAxisAngle(e,t){return this.applyQuaternion(Wh.setFromAxisAngle(e,t))}applyMatrix3(e){const t=this.x,n=this.y,r=this.z,s=e.elements;return this.x=s[0]*t+s[3]*n+s[6]*r,this.y=s[1]*t+s[4]*n+s[7]*r,this.z=s[2]*t+s[5]*n+s[8]*r,this}applyNormalMatrix(e){return this.applyMatrix3(e).normalize()}applyMatrix4(e){const t=this.x,n=this.y,r=this.z,s=e.elements,a=1/(s[3]*t+s[7]*n+s[11]*r+s[15]);return this.x=(s[0]*t+s[4]*n+s[8]*r+s[12])*a,this.y=(s[1]*t+s[5]*n+s[9]*r+s[13])*a,this.z=(s[2]*t+s[6]*n+s[10]*r+s[14])*a,this}applyQuaternion(e){const t=this.x,n=this.y,r=this.z,s=e.x,a=e.y,o=e.z,c=e.w,l=2*(a*r-o*n),u=2*(o*t-s*r),f=2*(s*n-a*t);return this.x=t+c*l+a*f-o*u,this.y=n+c*u+o*l-s*f,this.z=r+c*f+s*u-a*l,this}project(e){return this.applyMatrix4(e.matrixWorldInverse).applyMatrix4(e.projectionMatrix)}unproject(e){return this.applyMatrix4(e.projectionMatrixInverse).applyMatrix4(e.matrixWorld)}transformDirection(e){const t=this.x,n=this.y,r=this.z,s=e.elements;return this.x=s[0]*t+s[4]*n+s[8]*r,this.y=s[1]*t+s[5]*n+s[9]*r,this.z=s[2]*t+s[6]*n+s[10]*r,this.normalize()}divide(e){return this.x/=e.x,this.y/=e.y,this.z/=e.z,this}divideScalar(e){return this.multiplyScalar(1/e)}min(e){return this.x=Math.min(this.x,e.x),this.y=Math.min(this.y,e.y),this.z=Math.min(this.z,e.z),this}max(e){return this.x=Math.max(this.x,e.x),this.y=Math.max(this.y,e.y),this.z=Math.max(this.z,e.z),this}clamp(e,t){return this.x=ze(this.x,e.x,t.x),this.y=ze(this.y,e.y,t.y),this.z=ze(this.z,e.z,t.z),this}clampScalar(e,t){return this.x=ze(this.x,e,t),this.y=ze(this.y,e,t),this.z=ze(this.z,e,t),this}clampLength(e,t){const n=this.length();return this.divideScalar(n||1).multiplyScalar(ze(n,e,t))}floor(){return this.x=Math.floor(this.x),this.y=Math.floor(this.y),this.z=Math.floor(this.z),this}ceil(){return this.x=Math.ceil(this.x),this.y=Math.ceil(this.y),this.z=Math.ceil(this.z),this}round(){return this.x=Math.round(this.x),this.y=Math.round(this.y),this.z=Math.round(this.z),this}roundToZero(){return this.x=Math.trunc(this.x),this.y=Math.trunc(this.y),this.z=Math.trunc(this.z),this}negate(){return this.x=-this.x,this.y=-this.y,this.z=-this.z,this}dot(e){return this.x*e.x+this.y*e.y+this.z*e.z}lengthSq(){return this.x*this.x+this.y*this.y+this.z*this.z}length(){return Math.sqrt(this.x*this.x+this.y*this.y+this.z*this.z)}manhattanLength(){return Math.abs(this.x)+Math.abs(this.y)+Math.abs(this.z)}normalize(){return this.divideScalar(this.length()||1)}setLength(e){return this.normalize().multiplyScalar(e)}lerp(e,t){return this.x+=(e.x-this.x)*t,this.y+=(e.y-this.y)*t,this.z+=(e.z-this.z)*t,this}lerpVectors(e,t,n){return this.x=e.x+(t.x-e.x)*n,this.y=e.y+(t.y-e.y)*n,this.z=e.z+(t.z-e.z)*n,this}cross(e){return this.crossVectors(this,e)}crossVectors(e,t){const n=e.x,r=e.y,s=e.z,a=t.x,o=t.y,c=t.z;return this.x=r*c-s*o,this.y=s*a-n*c,this.z=n*o-r*a,this}projectOnVector(e){const t=e.lengthSq();if(t===0)return this.set(0,0,0);const n=e.dot(this)/t;return this.copy(e).multiplyScalar(n)}projectOnPlane(e){return Rc.copy(this).projectOnVector(e),this.sub(Rc)}reflect(e){return this.sub(Rc.copy(e).multiplyScalar(2*this.dot(e)))}angleTo(e){const t=Math.sqrt(this.lengthSq()*e.lengthSq());if(t===0)return Math.PI/2;const n=this.dot(e)/t;return Math.acos(ze(n,-1,1))}distanceTo(e){return Math.sqrt(this.distanceToSquared(e))}distanceToSquared(e){const t=this.x-e.x,n=this.y-e.y,r=this.z-e.z;return t*t+n*n+r*r}manhattanDistanceTo(e){return Math.abs(this.x-e.x)+Math.abs(this.y-e.y)+Math.abs(this.z-e.z)}setFromSpherical(e){return this.setFromSphericalCoords(e.radius,e.phi,e.theta)}setFromSphericalCoords(e,t,n){const r=Math.sin(t)*e;return this.x=r*Math.sin(n),this.y=Math.cos(t)*e,this.z=r*Math.cos(n),this}setFromCylindrical(e){return this.setFromCylindricalCoords(e.radius,e.theta,e.y)}setFromCylindricalCoords(e,t,n){return this.x=e*Math.sin(t),this.y=n,this.z=e*Math.cos(t),this}setFromMatrixPosition(e){const t=e.elements;return this.x=t[12],this.y=t[13],this.z=t[14],this}setFromMatrixScale(e){const t=this.setFromMatrixColumn(e,0).length(),n=this.setFromMatrixColumn(e,1).length(),r=this.setFromMatrixColumn(e,2).length();return this.x=t,this.y=n,this.z=r,this}setFromMatrixColumn(e,t){return this.fromArray(e.elements,t*4)}setFromMatrix3Column(e,t){return this.fromArray(e.elements,t*3)}setFromEuler(e){return this.x=e._x,this.y=e._y,this.z=e._z,this}setFromColor(e){return this.x=e.r,this.y=e.g,this.z=e.b,this}equals(e){return e.x===this.x&&e.y===this.y&&e.z===this.z}fromArray(e,t=0){return this.x=e[t],this.y=e[t+1],this.z=e[t+2],this}toArray(e=[],t=0){return e[t]=this.x,e[t+1]=this.y,e[t+2]=this.z,e}fromBufferAttribute(e,t){return this.x=e.getX(t),this.y=e.getY(t),this.z=e.getZ(t),this}random(){return this.x=Math.random(),this.y=Math.random(),this.z=Math.random(),this}randomDirection(){const e=Math.random()*Math.PI*2,t=Math.random()*2-1,n=Math.sqrt(1-t*t);return this.x=n*Math.cos(e),this.y=t,this.z=n*Math.sin(e),this}*[Symbol.iterator](){yield this.x,yield this.y,yield this.z}}const Rc=new N,Wh=new Bi;class Fe{constructor(e,t,n,r,s,a,o,c,l){Fe.prototype.isMatrix3=!0,this.elements=[1,0,0,0,1,0,0,0,1],e!==void 0&&this.set(e,t,n,r,s,a,o,c,l)}set(e,t,n,r,s,a,o,c,l){const u=this.elements;return u[0]=e,u[1]=r,u[2]=o,u[3]=t,u[4]=s,u[5]=c,u[6]=n,u[7]=a,u[8]=l,this}identity(){return this.set(1,0,0,0,1,0,0,0,1),this}copy(e){const t=this.elements,n=e.elements;return t[0]=n[0],t[1]=n[1],t[2]=n[2],t[3]=n[3],t[4]=n[4],t[5]=n[5],t[6]=n[6],t[7]=n[7],t[8]=n[8],this}extractBasis(e,t,n){return e.setFromMatrix3Column(this,0),t.setFromMatrix3Column(this,1),n.setFromMatrix3Column(this,2),this}setFromMatrix4(e){const t=e.elements;return this.set(t[0],t[4],t[8],t[1],t[5],t[9],t[2],t[6],t[10]),this}multiply(e){return this.multiplyMatrices(this,e)}premultiply(e){return this.multiplyMatrices(e,this)}multiplyMatrices(e,t){const n=e.elements,r=t.elements,s=this.elements,a=n[0],o=n[3],c=n[6],l=n[1],u=n[4],f=n[7],h=n[2],d=n[5],g=n[8],v=r[0],m=r[3],p=r[6],T=r[1],S=r[4],x=r[7],w=r[2],A=r[5],R=r[8];return s[0]=a*v+o*T+c*w,s[3]=a*m+o*S+c*A,s[6]=a*p+o*x+c*R,s[1]=l*v+u*T+f*w,s[4]=l*m+u*S+f*A,s[7]=l*p+u*x+f*R,s[2]=h*v+d*T+g*w,s[5]=h*m+d*S+g*A,s[8]=h*p+d*x+g*R,this}multiplyScalar(e){const t=this.elements;return t[0]*=e,t[3]*=e,t[6]*=e,t[1]*=e,t[4]*=e,t[7]*=e,t[2]*=e,t[5]*=e,t[8]*=e,this}determinant(){const e=this.elements,t=e[0],n=e[1],r=e[2],s=e[3],a=e[4],o=e[5],c=e[6],l=e[7],u=e[8];return t*a*u-t*o*l-n*s*u+n*o*c+r*s*l-r*a*c}invert(){const e=this.elements,t=e[0],n=e[1],r=e[2],s=e[3],a=e[4],o=e[5],c=e[6],l=e[7],u=e[8],f=u*a-o*l,h=o*c-u*s,d=l*s-a*c,g=t*f+n*h+r*d;if(g===0)return this.set(0,0,0,0,0,0,0,0,0);const v=1/g;return e[0]=f*v,e[1]=(r*l-u*n)*v,e[2]=(o*n-r*a)*v,e[3]=h*v,e[4]=(u*t-r*c)*v,e[5]=(r*s-o*t)*v,e[6]=d*v,e[7]=(n*c-l*t)*v,e[8]=(a*t-n*s)*v,this}transpose(){let e;const t=this.elements;return e=t[1],t[1]=t[3],t[3]=e,e=t[2],t[2]=t[6],t[6]=e,e=t[5],t[5]=t[7],t[7]=e,this}getNormalMatrix(e){return this.setFromMatrix4(e).invert().transpose()}transposeIntoArray(e){const t=this.elements;return e[0]=t[0],e[1]=t[3],e[2]=t[6],e[3]=t[1],e[4]=t[4],e[5]=t[7],e[6]=t[2],e[7]=t[5],e[8]=t[8],this}setUvTransform(e,t,n,r,s,a,o){const c=Math.cos(s),l=Math.sin(s);return this.set(n*c,n*l,-n*(c*a+l*o)+a+e,-r*l,r*c,-r*(-l*a+c*o)+o+t,0,0,1),this}scale(e,t){return this.premultiply(Cc.makeScale(e,t)),this}rotate(e){return this.premultiply(Cc.makeRotation(-e)),this}translate(e,t){return this.premultiply(Cc.makeTranslation(e,t)),this}makeTranslation(e,t){return e.isVector2?this.set(1,0,e.x,0,1,e.y,0,0,1):this.set(1,0,e,0,1,t,0,0,1),this}makeRotation(e){const t=Math.cos(e),n=Math.sin(e);return this.set(t,-n,0,n,t,0,0,0,1),this}makeScale(e,t){return this.set(e,0,0,0,t,0,0,0,1),this}equals(e){const t=this.elements,n=e.elements;for(let r=0;r<9;r++)if(t[r]!==n[r])return!1;return!0}fromArray(e,t=0){for(let n=0;n<9;n++)this.elements[n]=e[n+t];return this}toArray(e=[],t=0){const n=this.elements;return e[t]=n[0],e[t+1]=n[1],e[t+2]=n[2],e[t+3]=n[3],e[t+4]=n[4],e[t+5]=n[5],e[t+6]=n[6],e[t+7]=n[7],e[t+8]=n[8],e}clone(){return new this.constructor().fromArray(this.elements)}}const Cc=new Fe;function Xh(i){for(let e=i.length-1;e>=0;--e)if(i[e]>=65535)return!0;return!1}function Qs(i){return document.createElementNS("http://www.w3.org/1999/xhtml",i)}function P_(){const i=Qs("canvas");return i.style.display="block",i}const Yh={};function $s(i){i in Yh||(Yh[i]=!0,console.warn(i))}function D_(i,e,t){return new Promise(function(n,r){function s(){switch(i.clientWaitSync(e,i.SYNC_FLUSH_COMMANDS_BIT,0)){case i.WAIT_FAILED:r();break;case i.TIMEOUT_EXPIRED:setTimeout(s,t);break;default:n()}}setTimeout(s,t)})}const jh=new Fe().set(.4123908,.3575843,.1804808,.212639,.7151687,.0721923,.0193308,.1191948,.9505322),Zh=new Fe().set(3.2409699,-1.5373832,-.4986108,-.9692436,1.8759675,.0415551,.0556301,-.203977,1.0569715);function L_(){const i={enabled:!0,workingColorSpace:Jt,spaces:{},convert:function(r,s,a){return this.enabled===!1||s===a||!s||!a||(this.spaces[s].transfer===rt&&(r.r=mi(r.r),r.g=mi(r.g),r.b=mi(r.b)),this.spaces[s].primaries!==this.spaces[a].primaries&&(r.applyMatrix3(this.spaces[s].toXYZ),r.applyMatrix3(this.spaces[a].fromXYZ)),this.spaces[a].transfer===rt&&(r.r=Xr(r.r),r.g=Xr(r.g),r.b=Xr(r.b))),r},workingToColorSpace:function(r,s){return this.convert(r,this.workingColorSpace,s)},colorSpaceToWorking:function(r,s){return this.convert(r,s,this.workingColorSpace)},getPrimaries:function(r){return this.spaces[r].primaries},getTransfer:function(r){return r===Fi?$a:this.spaces[r].transfer},getToneMappingMode:function(r){return this.spaces[r].outputColorSpaceConfig.toneMappingMode||"standard"},getLuminanceCoefficients:function(r,s=this.workingColorSpace){return r.fromArray(this.spaces[s].luminanceCoefficients)},define:function(r){Object.assign(this.spaces,r)},_getMatrix:function(r,s,a){return r.copy(this.spaces[s].toXYZ).multiply(this.spaces[a].fromXYZ)},_getDrawingBufferColorSpace:function(r){return this.spaces[r].outputColorSpaceConfig.drawingBufferColorSpace},_getUnpackColorSpace:function(r=this.workingColorSpace){return this.spaces[r].workingColorSpaceConfig.unpackColorSpace},fromWorkingColorSpace:function(r,s){return $s("THREE.ColorManagement: .fromWorkingColorSpace() has been renamed to .workingToColorSpace()."),i.workingToColorSpace(r,s)},toWorkingColorSpace:function(r,s){return $s("THREE.ColorManagement: .toWorkingColorSpace() has been renamed to .colorSpaceToWorking()."),i.colorSpaceToWorking(r,s)}},e=[.64,.33,.3,.6,.15,.06],t=[.2126,.7152,.0722],n=[.3127,.329];return i.define({[Jt]:{primaries:e,whitePoint:n,transfer:$a,toXYZ:jh,fromXYZ:Zh,luminanceCoefficients:t,workingColorSpaceConfig:{unpackColorSpace:Ft},outputColorSpaceConfig:{drawingBufferColorSpace:Ft}},[Ft]:{primaries:e,whitePoint:n,transfer:rt,toXYZ:jh,fromXYZ:Zh,luminanceCoefficients:t,outputColorSpaceConfig:{drawingBufferColorSpace:Ft}}}),i}const Ze=L_();function mi(i){return i<.04045?i*.0773993808:Math.pow(i*.9478672986+.0521327014,2.4)}function Xr(i){return i<.0031308?i*12.92:1.055*Math.pow(i,.41666)-.055}let Yr;class N_{static getDataURL(e,t="image/png"){if(/^data:/i.test(e.src)||typeof HTMLCanvasElement>"u")return e.src;let n;if(e instanceof HTMLCanvasElement)n=e;else{Yr===void 0&&(Yr=Qs("canvas")),Yr.width=e.width,Yr.height=e.height;const r=Yr.getContext("2d");e instanceof ImageData?r.putImageData(e,0,0):r.drawImage(e,0,0,e.width,e.height),n=Yr}return n.toDataURL(t)}static sRGBToLinear(e){if(typeof HTMLImageElement<"u"&&e instanceof HTMLImageElement||typeof HTMLCanvasElement<"u"&&e instanceof HTMLCanvasElement||typeof ImageBitmap<"u"&&e instanceof ImageBitmap){const t=Qs("canvas");t.width=e.width,t.height=e.height;const n=t.getContext("2d");n.drawImage(e,0,0,e.width,e.height);const r=n.getImageData(0,0,e.width,e.height),s=r.data;for(let a=0;a<s.length;a++)s[a]=mi(s[a]/255)*255;return n.putImageData(r,0,0),t}else if(e.data){const t=e.data.slice(0);for(let n=0;n<t.length;n++)t instanceof Uint8Array||t instanceof Uint8ClampedArray?t[n]=Math.floor(mi(t[n]/255)*255):t[n]=mi(t[n]);return{data:t,width:e.width,height:e.height}}else return console.warn("THREE.ImageUtils.sRGBToLinear(): Unsupported image type. No color space conversion applied."),e}}let U_=0;class Ic{constructor(e=null){this.isSource=!0,Object.defineProperty(this,"id",{value:U_++}),this.uuid=Ln(),this.data=e,this.dataReady=!0,this.version=0}getSize(e){const t=this.data;return typeof HTMLVideoElement<"u"&&t instanceof HTMLVideoElement?e.set(t.videoWidth,t.videoHeight,0):t instanceof VideoFrame?e.set(t.displayHeight,t.displayWidth,0):t!==null?e.set(t.width,t.height,t.depth||0):e.set(0,0,0),e}set needsUpdate(e){e===!0&&this.version++}toJSON(e){const t=e===void 0||typeof e=="string";if(!t&&e.images[this.uuid]!==void 0)return e.images[this.uuid];const n={uuid:this.uuid,url:""},r=this.data;if(r!==null){let s;if(Array.isArray(r)){s=[];for(let a=0,o=r.length;a<o;a++)r[a].isDataTexture?s.push(Pc(r[a].image)):s.push(Pc(r[a]))}else s=Pc(r);n.url=s}return t||(e.images[this.uuid]=n),n}}function Pc(i){return typeof HTMLImageElement<"u"&&i instanceof HTMLImageElement||typeof HTMLCanvasElement<"u"&&i instanceof HTMLCanvasElement||typeof ImageBitmap<"u"&&i instanceof ImageBitmap?N_.getDataURL(i):i.data?{data:Array.from(i.data),width:i.width,height:i.height,type:i.data.constructor.name}:(console.warn("THREE.Texture: Unable to serialize Texture."),{})}let O_=0;const Dc=new N;class It extends Vr{constructor(e=It.DEFAULT_IMAGE,t=It.DEFAULT_MAPPING,n=Oi,r=Oi,s=hn,a=pi,o=En,c=qn,l=It.DEFAULT_ANISOTROPY,u=Fi){super(),this.isTexture=!0,Object.defineProperty(this,"id",{value:O_++}),this.uuid=Ln(),this.name="",this.source=new Ic(e),this.mipmaps=[],this.mapping=t,this.channel=0,this.wrapS=n,this.wrapT=r,this.magFilter=s,this.minFilter=a,this.anisotropy=l,this.format=o,this.internalFormat=null,this.type=c,this.offset=new Xe(0,0),this.repeat=new Xe(1,1),this.center=new Xe(0,0),this.rotation=0,this.matrixAutoUpdate=!0,this.matrix=new Fe,this.generateMipmaps=!0,this.premultiplyAlpha=!1,this.flipY=!0,this.unpackAlignment=4,this.colorSpace=u,this.userData={},this.updateRanges=[],this.version=0,this.onUpdate=null,this.renderTarget=null,this.isRenderTargetTexture=!1,this.isArrayTexture=!!(e&&e.depth&&e.depth>1),this.pmremVersion=0}get width(){return this.source.getSize(Dc).x}get height(){return this.source.getSize(Dc).y}get depth(){return this.source.getSize(Dc).z}get image(){return this.source.data}set image(e=null){this.source.data=e}updateMatrix(){this.matrix.setUvTransform(this.offset.x,this.offset.y,this.repeat.x,this.repeat.y,this.rotation,this.center.x,this.center.y)}addUpdateRange(e,t){this.updateRanges.push({start:e,count:t})}clearUpdateRanges(){this.updateRanges.length=0}clone(){return new this.constructor().copy(this)}copy(e){return this.name=e.name,this.source=e.source,this.mipmaps=e.mipmaps.slice(0),this.mapping=e.mapping,this.channel=e.channel,this.wrapS=e.wrapS,this.wrapT=e.wrapT,this.magFilter=e.magFilter,this.minFilter=e.minFilter,this.anisotropy=e.anisotropy,this.format=e.format,this.internalFormat=e.internalFormat,this.type=e.type,this.offset.copy(e.offset),this.repeat.copy(e.repeat),this.center.copy(e.center),this.rotation=e.rotation,this.matrixAutoUpdate=e.matrixAutoUpdate,this.matrix.copy(e.matrix),this.generateMipmaps=e.generateMipmaps,this.premultiplyAlpha=e.premultiplyAlpha,this.flipY=e.flipY,this.unpackAlignment=e.unpackAlignment,this.colorSpace=e.colorSpace,this.renderTarget=e.renderTarget,this.isRenderTargetTexture=e.isRenderTargetTexture,this.isArrayTexture=e.isArrayTexture,this.userData=JSON.parse(JSON.stringify(e.userData)),this.needsUpdate=!0,this}setValues(e){for(const t in e){const n=e[t];if(n===void 0){console.warn(`THREE.Texture.setValues(): parameter '${t}' has value of undefined.`);continue}const r=this[t];if(r===void 0){console.warn(`THREE.Texture.setValues(): property '${t}' does not exist.`);continue}r&&n&&r.isVector2&&n.isVector2||r&&n&&r.isVector3&&n.isVector3||r&&n&&r.isMatrix3&&n.isMatrix3?r.copy(n):this[t]=n}}toJSON(e){const t=e===void 0||typeof e=="string";if(!t&&e.textures[this.uuid]!==void 0)return e.textures[this.uuid];const n={metadata:{version:4.7,type:"Texture",generator:"Texture.toJSON"},uuid:this.uuid,name:this.name,image:this.source.toJSON(e).uuid,mapping:this.mapping,channel:this.channel,repeat:[this.repeat.x,this.repeat.y],offset:[this.offset.x,this.offset.y],center:[this.center.x,this.center.y],rotation:this.rotation,wrap:[this.wrapS,this.wrapT],format:this.format,internalFormat:this.internalFormat,type:this.type,colorSpace:this.colorSpace,minFilter:this.minFilter,magFilter:this.magFilter,anisotropy:this.anisotropy,flipY:this.flipY,generateMipmaps:this.generateMipmaps,premultiplyAlpha:this.premultiplyAlpha,unpackAlignment:this.unpackAlignment};return Object.keys(this.userData).length>0&&(n.userData=this.userData),t||(e.textures[this.uuid]=n),n}dispose(){this.dispatchEvent({type:"dispose"})}transformUv(e){if(this.mapping!==bh)return e;if(e.applyMatrix3(this.matrix),e.x<0||e.x>1)switch(this.wrapS){case Hr:e.x=e.x-Math.floor(e.x);break;case Oi:e.x=e.x<0?0:1;break;case ja:Math.abs(Math.floor(e.x)%2)===1?e.x=Math.ceil(e.x)-e.x:e.x=e.x-Math.floor(e.x);break}if(e.y<0||e.y>1)switch(this.wrapT){case Hr:e.y=e.y-Math.floor(e.y);break;case Oi:e.y=e.y<0?0:1;break;case ja:Math.abs(Math.floor(e.y)%2)===1?e.y=Math.ceil(e.y)-e.y:e.y=e.y-Math.floor(e.y);break}return this.flipY&&(e.y=1-e.y),e}set needsUpdate(e){e===!0&&(this.version++,this.source.needsUpdate=!0)}set needsPMREMUpdate(e){e===!0&&this.pmremVersion++}}It.DEFAULT_IMAGE=null,It.DEFAULT_MAPPING=bh,It.DEFAULT_ANISOTROPY=1;class Qe{constructor(e=0,t=0,n=0,r=1){Qe.prototype.isVector4=!0,this.x=e,this.y=t,this.z=n,this.w=r}get width(){return this.z}set width(e){this.z=e}get height(){return this.w}set height(e){this.w=e}set(e,t,n,r){return this.x=e,this.y=t,this.z=n,this.w=r,this}setScalar(e){return this.x=e,this.y=e,this.z=e,this.w=e,this}setX(e){return this.x=e,this}setY(e){return this.y=e,this}setZ(e){return this.z=e,this}setW(e){return this.w=e,this}setComponent(e,t){switch(e){case 0:this.x=t;break;case 1:this.y=t;break;case 2:this.z=t;break;case 3:this.w=t;break;default:throw new Error("index is out of range: "+e)}return this}getComponent(e){switch(e){case 0:return this.x;case 1:return this.y;case 2:return this.z;case 3:return this.w;default:throw new Error("index is out of range: "+e)}}clone(){return new this.constructor(this.x,this.y,this.z,this.w)}copy(e){return this.x=e.x,this.y=e.y,this.z=e.z,this.w=e.w!==void 0?e.w:1,this}add(e){return this.x+=e.x,this.y+=e.y,this.z+=e.z,this.w+=e.w,this}addScalar(e){return this.x+=e,this.y+=e,this.z+=e,this.w+=e,this}addVectors(e,t){return this.x=e.x+t.x,this.y=e.y+t.y,this.z=e.z+t.z,this.w=e.w+t.w,this}addScaledVector(e,t){return this.x+=e.x*t,this.y+=e.y*t,this.z+=e.z*t,this.w+=e.w*t,this}sub(e){return this.x-=e.x,this.y-=e.y,this.z-=e.z,this.w-=e.w,this}subScalar(e){return this.x-=e,this.y-=e,this.z-=e,this.w-=e,this}subVectors(e,t){return this.x=e.x-t.x,this.y=e.y-t.y,this.z=e.z-t.z,this.w=e.w-t.w,this}multiply(e){return this.x*=e.x,this.y*=e.y,this.z*=e.z,this.w*=e.w,this}multiplyScalar(e){return this.x*=e,this.y*=e,this.z*=e,this.w*=e,this}applyMatrix4(e){const t=this.x,n=this.y,r=this.z,s=this.w,a=e.elements;return this.x=a[0]*t+a[4]*n+a[8]*r+a[12]*s,this.y=a[1]*t+a[5]*n+a[9]*r+a[13]*s,this.z=a[2]*t+a[6]*n+a[10]*r+a[14]*s,this.w=a[3]*t+a[7]*n+a[11]*r+a[15]*s,this}divide(e){return this.x/=e.x,this.y/=e.y,this.z/=e.z,this.w/=e.w,this}divideScalar(e){return this.multiplyScalar(1/e)}setAxisAngleFromQuaternion(e){this.w=2*Math.acos(e.w);const t=Math.sqrt(1-e.w*e.w);return t<1e-4?(this.x=1,this.y=0,this.z=0):(this.x=e.x/t,this.y=e.y/t,this.z=e.z/t),this}setAxisAngleFromRotationMatrix(e){let t,n,r,s;const c=e.elements,l=c[0],u=c[4],f=c[8],h=c[1],d=c[5],g=c[9],v=c[2],m=c[6],p=c[10];if(Math.abs(u-h)<.01&&Math.abs(f-v)<.01&&Math.abs(g-m)<.01){if(Math.abs(u+h)<.1&&Math.abs(f+v)<.1&&Math.abs(g+m)<.1&&Math.abs(l+d+p-3)<.1)return this.set(1,0,0,0),this;t=Math.PI;const S=(l+1)/2,x=(d+1)/2,w=(p+1)/2,A=(u+h)/4,R=(f+v)/4,L=(g+m)/4;return S>x&&S>w?S<.01?(n=0,r=.707106781,s=.707106781):(n=Math.sqrt(S),r=A/n,s=R/n):x>w?x<.01?(n=.707106781,r=0,s=.707106781):(r=Math.sqrt(x),n=A/r,s=L/r):w<.01?(n=.707106781,r=.707106781,s=0):(s=Math.sqrt(w),n=R/s,r=L/s),this.set(n,r,s,t),this}let T=Math.sqrt((m-g)*(m-g)+(f-v)*(f-v)+(h-u)*(h-u));return Math.abs(T)<.001&&(T=1),this.x=(m-g)/T,this.y=(f-v)/T,this.z=(h-u)/T,this.w=Math.acos((l+d+p-1)/2),this}setFromMatrixPosition(e){const t=e.elements;return this.x=t[12],this.y=t[13],this.z=t[14],this.w=t[15],this}min(e){return this.x=Math.min(this.x,e.x),this.y=Math.min(this.y,e.y),this.z=Math.min(this.z,e.z),this.w=Math.min(this.w,e.w),this}max(e){return this.x=Math.max(this.x,e.x),this.y=Math.max(this.y,e.y),this.z=Math.max(this.z,e.z),this.w=Math.max(this.w,e.w),this}clamp(e,t){return this.x=ze(this.x,e.x,t.x),this.y=ze(this.y,e.y,t.y),this.z=ze(this.z,e.z,t.z),this.w=ze(this.w,e.w,t.w),this}clampScalar(e,t){return this.x=ze(this.x,e,t),this.y=ze(this.y,e,t),this.z=ze(this.z,e,t),this.w=ze(this.w,e,t),this}clampLength(e,t){const n=this.length();return this.divideScalar(n||1).multiplyScalar(ze(n,e,t))}floor(){return this.x=Math.floor(this.x),this.y=Math.floor(this.y),this.z=Math.floor(this.z),this.w=Math.floor(this.w),this}ceil(){return this.x=Math.ceil(this.x),this.y=Math.ceil(this.y),this.z=Math.ceil(this.z),this.w=Math.ceil(this.w),this}round(){return this.x=Math.round(this.x),this.y=Math.round(this.y),this.z=Math.round(this.z),this.w=Math.round(this.w),this}roundToZero(){return this.x=Math.trunc(this.x),this.y=Math.trunc(this.y),this.z=Math.trunc(this.z),this.w=Math.trunc(this.w),this}negate(){return this.x=-this.x,this.y=-this.y,this.z=-this.z,this.w=-this.w,this}dot(e){return this.x*e.x+this.y*e.y+this.z*e.z+this.w*e.w}lengthSq(){return this.x*this.x+this.y*this.y+this.z*this.z+this.w*this.w}length(){return Math.sqrt(this.x*this.x+this.y*this.y+this.z*this.z+this.w*this.w)}manhattanLength(){return Math.abs(this.x)+Math.abs(this.y)+Math.abs(this.z)+Math.abs(this.w)}normalize(){return this.divideScalar(this.length()||1)}setLength(e){return this.normalize().multiplyScalar(e)}lerp(e,t){return this.x+=(e.x-this.x)*t,this.y+=(e.y-this.y)*t,this.z+=(e.z-this.z)*t,this.w+=(e.w-this.w)*t,this}lerpVectors(e,t,n){return this.x=e.x+(t.x-e.x)*n,this.y=e.y+(t.y-e.y)*n,this.z=e.z+(t.z-e.z)*n,this.w=e.w+(t.w-e.w)*n,this}equals(e){return e.x===this.x&&e.y===this.y&&e.z===this.z&&e.w===this.w}fromArray(e,t=0){return this.x=e[t],this.y=e[t+1],this.z=e[t+2],this.w=e[t+3],this}toArray(e=[],t=0){return e[t]=this.x,e[t+1]=this.y,e[t+2]=this.z,e[t+3]=this.w,e}fromBufferAttribute(e,t){return this.x=e.getX(t),this.y=e.getY(t),this.z=e.getZ(t),this.w=e.getW(t),this}random(){return this.x=Math.random(),this.y=Math.random(),this.z=Math.random(),this.w=Math.random(),this}*[Symbol.iterator](){yield this.x,yield this.y,yield this.z,yield this.w}}class F_ extends Vr{constructor(e=1,t=1,n={}){super(),n=Object.assign({generateMipmaps:!1,internalFormat:null,minFilter:hn,depthBuffer:!0,stencilBuffer:!1,resolveDepthBuffer:!0,resolveStencilBuffer:!0,depthTexture:null,samples:0,count:1,depth:1,multiview:!1},n),this.isRenderTarget=!0,this.width=e,this.height=t,this.depth=n.depth,this.scissor=new Qe(0,0,e,t),this.scissorTest=!1,this.viewport=new Qe(0,0,e,t);const r={width:e,height:t,depth:n.depth},s=new It(r);this.textures=[];const a=n.count;for(let o=0;o<a;o++)this.textures[o]=s.clone(),this.textures[o].isRenderTargetTexture=!0,this.textures[o].renderTarget=this;this._setTextureOptions(n),this.depthBuffer=n.depthBuffer,this.stencilBuffer=n.stencilBuffer,this.resolveDepthBuffer=n.resolveDepthBuffer,this.resolveStencilBuffer=n.resolveStencilBuffer,this._depthTexture=null,this.depthTexture=n.depthTexture,this.samples=n.samples,this.multiview=n.multiview}_setTextureOptions(e={}){const t={minFilter:hn,generateMipmaps:!1,flipY:!1,internalFormat:null};e.mapping!==void 0&&(t.mapping=e.mapping),e.wrapS!==void 0&&(t.wrapS=e.wrapS),e.wrapT!==void 0&&(t.wrapT=e.wrapT),e.wrapR!==void 0&&(t.wrapR=e.wrapR),e.magFilter!==void 0&&(t.magFilter=e.magFilter),e.minFilter!==void 0&&(t.minFilter=e.minFilter),e.format!==void 0&&(t.format=e.format),e.type!==void 0&&(t.type=e.type),e.anisotropy!==void 0&&(t.anisotropy=e.anisotropy),e.colorSpace!==void 0&&(t.colorSpace=e.colorSpace),e.flipY!==void 0&&(t.flipY=e.flipY),e.generateMipmaps!==void 0&&(t.generateMipmaps=e.generateMipmaps),e.internalFormat!==void 0&&(t.internalFormat=e.internalFormat);for(let n=0;n<this.textures.length;n++)this.textures[n].setValues(t)}get texture(){return this.textures[0]}set texture(e){this.textures[0]=e}set depthTexture(e){this._depthTexture!==null&&(this._depthTexture.renderTarget=null),e!==null&&(e.renderTarget=this),this._depthTexture=e}get depthTexture(){return this._depthTexture}setSize(e,t,n=1){if(this.width!==e||this.height!==t||this.depth!==n){this.width=e,this.height=t,this.depth=n;for(let r=0,s=this.textures.length;r<s;r++)this.textures[r].image.width=e,this.textures[r].image.height=t,this.textures[r].image.depth=n,this.textures[r].isArrayTexture=this.textures[r].image.depth>1;this.dispose()}this.viewport.set(0,0,e,t),this.scissor.set(0,0,e,t)}clone(){return new this.constructor().copy(this)}copy(e){this.width=e.width,this.height=e.height,this.depth=e.depth,this.scissor.copy(e.scissor),this.scissorTest=e.scissorTest,this.viewport.copy(e.viewport),this.textures.length=0;for(let t=0,n=e.textures.length;t<n;t++){this.textures[t]=e.textures[t].clone(),this.textures[t].isRenderTargetTexture=!0,this.textures[t].renderTarget=this;const r=Object.assign({},e.textures[t].image);this.textures[t].source=new Ic(r)}return this.depthBuffer=e.depthBuffer,this.stencilBuffer=e.stencilBuffer,this.resolveDepthBuffer=e.resolveDepthBuffer,this.resolveStencilBuffer=e.resolveStencilBuffer,e.depthTexture!==null&&(this.depthTexture=e.depthTexture.clone()),this.samples=e.samples,this}dispose(){this.dispatchEvent({type:"dispose"})}}class cr extends F_{constructor(e=1,t=1,n={}){super(e,t,n),this.isWebGLRenderTarget=!0}}class qh extends It{constructor(e=null,t=1,n=1,r=1){super(null),this.isDataArrayTexture=!0,this.image={data:e,width:t,height:n,depth:r},this.magFilter=qt,this.minFilter=qt,this.wrapR=Oi,this.generateMipmaps=!1,this.flipY=!1,this.unpackAlignment=1,this.layerUpdates=new Set}addLayerUpdate(e){this.layerUpdates.add(e)}clearLayerUpdates(){this.layerUpdates.clear()}}class B_ extends It{constructor(e=null,t=1,n=1,r=1){super(null),this.isData3DTexture=!0,this.image={data:e,width:t,height:n,depth:r},this.magFilter=qt,this.minFilter=qt,this.wrapR=Oi,this.generateMipmaps=!1,this.flipY=!1,this.unpackAlignment=1}}class gi{constructor(e=new N(1/0,1/0,1/0),t=new N(-1/0,-1/0,-1/0)){this.isBox3=!0,this.min=e,this.max=t}set(e,t){return this.min.copy(e),this.max.copy(t),this}setFromArray(e){this.makeEmpty();for(let t=0,n=e.length;t<n;t+=3)this.expandByPoint(Un.fromArray(e,t));return this}setFromBufferAttribute(e){this.makeEmpty();for(let t=0,n=e.count;t<n;t++)this.expandByPoint(Un.fromBufferAttribute(e,t));return this}setFromPoints(e){this.makeEmpty();for(let t=0,n=e.length;t<n;t++)this.expandByPoint(e[t]);return this}setFromCenterAndSize(e,t){const n=Un.copy(t).multiplyScalar(.5);return this.min.copy(e).sub(n),this.max.copy(e).add(n),this}setFromObject(e,t=!1){return this.makeEmpty(),this.expandByObject(e,t)}clone(){return new this.constructor().copy(this)}copy(e){return this.min.copy(e.min),this.max.copy(e.max),this}makeEmpty(){return this.min.x=this.min.y=this.min.z=1/0,this.max.x=this.max.y=this.max.z=-1/0,this}isEmpty(){return this.max.x<this.min.x||this.max.y<this.min.y||this.max.z<this.min.z}getCenter(e){return this.isEmpty()?e.set(0,0,0):e.addVectors(this.min,this.max).multiplyScalar(.5)}getSize(e){return this.isEmpty()?e.set(0,0,0):e.subVectors(this.max,this.min)}expandByPoint(e){return this.min.min(e),this.max.max(e),this}expandByVector(e){return this.min.sub(e),this.max.add(e),this}expandByScalar(e){return this.min.addScalar(-e),this.max.addScalar(e),this}expandByObject(e,t=!1){e.updateWorldMatrix(!1,!1);const n=e.geometry;if(n!==void 0){const s=n.getAttribute("position");if(t===!0&&s!==void 0&&e.isInstancedMesh!==!0)for(let a=0,o=s.count;a<o;a++)e.isMesh===!0?e.getVertexPosition(a,Un):Un.fromBufferAttribute(s,a),Un.applyMatrix4(e.matrixWorld),this.expandByPoint(Un);else e.boundingBox!==void 0?(e.boundingBox===null&&e.computeBoundingBox(),to.copy(e.boundingBox)):(n.boundingBox===null&&n.computeBoundingBox(),to.copy(n.boundingBox)),to.applyMatrix4(e.matrixWorld),this.union(to)}const r=e.children;for(let s=0,a=r.length;s<a;s++)this.expandByObject(r[s],t);return this}containsPoint(e){return e.x>=this.min.x&&e.x<=this.max.x&&e.y>=this.min.y&&e.y<=this.max.y&&e.z>=this.min.z&&e.z<=this.max.z}containsBox(e){return this.min.x<=e.min.x&&e.max.x<=this.max.x&&this.min.y<=e.min.y&&e.max.y<=this.max.y&&this.min.z<=e.min.z&&e.max.z<=this.max.z}getParameter(e,t){return t.set((e.x-this.min.x)/(this.max.x-this.min.x),(e.y-this.min.y)/(this.max.y-this.min.y),(e.z-this.min.z)/(this.max.z-this.min.z))}intersectsBox(e){return e.max.x>=this.min.x&&e.min.x<=this.max.x&&e.max.y>=this.min.y&&e.min.y<=this.max.y&&e.max.z>=this.min.z&&e.min.z<=this.max.z}intersectsSphere(e){return this.clampPoint(e.center,Un),Un.distanceToSquared(e.center)<=e.radius*e.radius}intersectsPlane(e){let t,n;return e.normal.x>0?(t=e.normal.x*this.min.x,n=e.normal.x*this.max.x):(t=e.normal.x*this.max.x,n=e.normal.x*this.min.x),e.normal.y>0?(t+=e.normal.y*this.min.y,n+=e.normal.y*this.max.y):(t+=e.normal.y*this.max.y,n+=e.normal.y*this.min.y),e.normal.z>0?(t+=e.normal.z*this.min.z,n+=e.normal.z*this.max.z):(t+=e.normal.z*this.max.z,n+=e.normal.z*this.min.z),t<=-e.constant&&n>=-e.constant}intersectsTriangle(e){if(this.isEmpty())return!1;this.getCenter(ea),no.subVectors(this.max,ea),jr.subVectors(e.a,ea),Zr.subVectors(e.b,ea),qr.subVectors(e.c,ea),ki.subVectors(Zr,jr),zi.subVectors(qr,Zr),ur.subVectors(jr,qr);let t=[0,-ki.z,ki.y,0,-zi.z,zi.y,0,-ur.z,ur.y,ki.z,0,-ki.x,zi.z,0,-zi.x,ur.z,0,-ur.x,-ki.y,ki.x,0,-zi.y,zi.x,0,-ur.y,ur.x,0];return!Lc(t,jr,Zr,qr,no)||(t=[1,0,0,0,1,0,0,0,1],!Lc(t,jr,Zr,qr,no))?!1:(io.crossVectors(ki,zi),t=[io.x,io.y,io.z],Lc(t,jr,Zr,qr,no))}clampPoint(e,t){return t.copy(e).clamp(this.min,this.max)}distanceToPoint(e){return this.clampPoint(e,Un).distanceTo(e)}getBoundingSphere(e){return this.isEmpty()?e.makeEmpty():(this.getCenter(e.center),e.radius=this.getSize(Un).length()*.5),e}intersect(e){return this.min.max(e.min),this.max.min(e.max),this.isEmpty()&&this.makeEmpty(),this}union(e){return this.min.min(e.min),this.max.max(e.max),this}applyMatrix4(e){return this.isEmpty()?this:(vi[0].set(this.min.x,this.min.y,this.min.z).applyMatrix4(e),vi[1].set(this.min.x,this.min.y,this.max.z).applyMatrix4(e),vi[2].set(this.min.x,this.max.y,this.min.z).applyMatrix4(e),vi[3].set(this.min.x,this.max.y,this.max.z).applyMatrix4(e),vi[4].set(this.max.x,this.min.y,this.min.z).applyMatrix4(e),vi[5].set(this.max.x,this.min.y,this.max.z).applyMatrix4(e),vi[6].set(this.max.x,this.max.y,this.min.z).applyMatrix4(e),vi[7].set(this.max.x,this.max.y,this.max.z).applyMatrix4(e),this.setFromPoints(vi),this)}translate(e){return this.min.add(e),this.max.add(e),this}equals(e){return e.min.equals(this.min)&&e.max.equals(this.max)}toJSON(){return{min:this.min.toArray(),max:this.max.toArray()}}fromJSON(e){return this.min.fromArray(e.min),this.max.fromArray(e.max),this}}const vi=[new N,new N,new N,new N,new N,new N,new N,new N],Un=new N,to=new gi,jr=new N,Zr=new N,qr=new N,ki=new N,zi=new N,ur=new N,ea=new N,no=new N,io=new N,fr=new N;function Lc(i,e,t,n,r){for(let s=0,a=i.length-3;s<=a;s+=3){fr.fromArray(i,s);const o=r.x*Math.abs(fr.x)+r.y*Math.abs(fr.y)+r.z*Math.abs(fr.z),c=e.dot(fr),l=t.dot(fr),u=n.dot(fr);if(Math.max(-Math.max(c,l,u),Math.min(c,l,u))>o)return!1}return!0}const k_=new gi,ta=new N,Nc=new N;class Kn{constructor(e=new N,t=-1){this.isSphere=!0,this.center=e,this.radius=t}set(e,t){return this.center.copy(e),this.radius=t,this}setFromPoints(e,t){const n=this.center;t!==void 0?n.copy(t):k_.setFromPoints(e).getCenter(n);let r=0;for(let s=0,a=e.length;s<a;s++)r=Math.max(r,n.distanceToSquared(e[s]));return this.radius=Math.sqrt(r),this}copy(e){return this.center.copy(e.center),this.radius=e.radius,this}isEmpty(){return this.radius<0}makeEmpty(){return this.center.set(0,0,0),this.radius=-1,this}containsPoint(e){return e.distanceToSquared(this.center)<=this.radius*this.radius}distanceToPoint(e){return e.distanceTo(this.center)-this.radius}intersectsSphere(e){const t=this.radius+e.radius;return e.center.distanceToSquared(this.center)<=t*t}intersectsBox(e){return e.intersectsSphere(this)}intersectsPlane(e){return Math.abs(e.distanceToPoint(this.center))<=this.radius}clampPoint(e,t){const n=this.center.distanceToSquared(e);return t.copy(e),n>this.radius*this.radius&&(t.sub(this.center).normalize(),t.multiplyScalar(this.radius).add(this.center)),t}getBoundingBox(e){return this.isEmpty()?(e.makeEmpty(),e):(e.set(this.center,this.center),e.expandByScalar(this.radius),e)}applyMatrix4(e){return this.center.applyMatrix4(e),this.radius=this.radius*e.getMaxScaleOnAxis(),this}translate(e){return this.center.add(e),this}expandByPoint(e){if(this.isEmpty())return this.center.copy(e),this.radius=0,this;ta.subVectors(e,this.center);const t=ta.lengthSq();if(t>this.radius*this.radius){const n=Math.sqrt(t),r=(n-this.radius)*.5;this.center.addScaledVector(ta,r/n),this.radius+=r}return this}union(e){return e.isEmpty()?this:this.isEmpty()?(this.copy(e),this):(this.center.equals(e.center)===!0?this.radius=Math.max(this.radius,e.radius):(Nc.subVectors(e.center,this.center).setLength(e.radius),this.expandByPoint(ta.copy(e.center).add(Nc)),this.expandByPoint(ta.copy(e.center).sub(Nc))),this)}equals(e){return e.center.equals(this.center)&&e.radius===this.radius}clone(){return new this.constructor().copy(this)}toJSON(){return{radius:this.radius,center:this.center.toArray()}}fromJSON(e){return this.radius=e.radius,this.center.fromArray(e.center),this}}const _i=new N,Uc=new N,ro=new N,Hi=new N,Oc=new N,so=new N,Fc=new N;class ao{constructor(e=new N,t=new N(0,0,-1)){this.origin=e,this.direction=t}set(e,t){return this.origin.copy(e),this.direction.copy(t),this}copy(e){return this.origin.copy(e.origin),this.direction.copy(e.direction),this}at(e,t){return t.copy(this.origin).addScaledVector(this.direction,e)}lookAt(e){return this.direction.copy(e).sub(this.origin).normalize(),this}recast(e){return this.origin.copy(this.at(e,_i)),this}closestPointToPoint(e,t){t.subVectors(e,this.origin);const n=t.dot(this.direction);return n<0?t.copy(this.origin):t.copy(this.origin).addScaledVector(this.direction,n)}distanceToPoint(e){return Math.sqrt(this.distanceSqToPoint(e))}distanceSqToPoint(e){const t=_i.subVectors(e,this.origin).dot(this.direction);return t<0?this.origin.distanceToSquared(e):(_i.copy(this.origin).addScaledVector(this.direction,t),_i.distanceToSquared(e))}distanceSqToSegment(e,t,n,r){Uc.copy(e).add(t).multiplyScalar(.5),ro.copy(t).sub(e).normalize(),Hi.copy(this.origin).sub(Uc);const s=e.distanceTo(t)*.5,a=-this.direction.dot(ro),o=Hi.dot(this.direction),c=-Hi.dot(ro),l=Hi.lengthSq(),u=Math.abs(1-a*a);let f,h,d,g;if(u>0)if(f=a*c-o,h=a*o-c,g=s*u,f>=0)if(h>=-g)if(h<=g){const v=1/u;f*=v,h*=v,d=f*(f+a*h+2*o)+h*(a*f+h+2*c)+l}else h=s,f=Math.max(0,-(a*h+o)),d=-f*f+h*(h+2*c)+l;else h=-s,f=Math.max(0,-(a*h+o)),d=-f*f+h*(h+2*c)+l;else h<=-g?(f=Math.max(0,-(-a*s+o)),h=f>0?-s:Math.min(Math.max(-s,-c),s),d=-f*f+h*(h+2*c)+l):h<=g?(f=0,h=Math.min(Math.max(-s,-c),s),d=h*(h+2*c)+l):(f=Math.max(0,-(a*s+o)),h=f>0?s:Math.min(Math.max(-s,-c),s),d=-f*f+h*(h+2*c)+l);else h=a>0?-s:s,f=Math.max(0,-(a*h+o)),d=-f*f+h*(h+2*c)+l;return n&&n.copy(this.origin).addScaledVector(this.direction,f),r&&r.copy(Uc).addScaledVector(ro,h),d}intersectSphere(e,t){_i.subVectors(e.center,this.origin);const n=_i.dot(this.direction),r=_i.dot(_i)-n*n,s=e.radius*e.radius;if(r>s)return null;const a=Math.sqrt(s-r),o=n-a,c=n+a;return c<0?null:o<0?this.at(c,t):this.at(o,t)}intersectsSphere(e){return e.radius<0?!1:this.distanceSqToPoint(e.center)<=e.radius*e.radius}distanceToPlane(e){const t=e.normal.dot(this.direction);if(t===0)return e.distanceToPoint(this.origin)===0?0:null;const n=-(this.origin.dot(e.normal)+e.constant)/t;return n>=0?n:null}intersectPlane(e,t){const n=this.distanceToPlane(e);return n===null?null:this.at(n,t)}intersectsPlane(e){const t=e.distanceToPoint(this.origin);return t===0||e.normal.dot(this.direction)*t<0}intersectBox(e,t){let n,r,s,a,o,c;const l=1/this.direction.x,u=1/this.direction.y,f=1/this.direction.z,h=this.origin;return l>=0?(n=(e.min.x-h.x)*l,r=(e.max.x-h.x)*l):(n=(e.max.x-h.x)*l,r=(e.min.x-h.x)*l),u>=0?(s=(e.min.y-h.y)*u,a=(e.max.y-h.y)*u):(s=(e.max.y-h.y)*u,a=(e.min.y-h.y)*u),n>a||s>r||((s>n||isNaN(n))&&(n=s),(a<r||isNaN(r))&&(r=a),f>=0?(o=(e.min.z-h.z)*f,c=(e.max.z-h.z)*f):(o=(e.max.z-h.z)*f,c=(e.min.z-h.z)*f),n>c||o>r)||((o>n||n!==n)&&(n=o),(c<r||r!==r)&&(r=c),r<0)?null:this.at(n>=0?n:r,t)}intersectsBox(e){return this.intersectBox(e,_i)!==null}intersectTriangle(e,t,n,r,s){Oc.subVectors(t,e),so.subVectors(n,e),Fc.crossVectors(Oc,so);let a=this.direction.dot(Fc),o;if(a>0){if(r)return null;o=1}else if(a<0)o=-1,a=-a;else return null;Hi.subVectors(this.origin,e);const c=o*this.direction.dot(so.crossVectors(Hi,so));if(c<0)return null;const l=o*this.direction.dot(Oc.cross(Hi));if(l<0||c+l>a)return null;const u=-o*Hi.dot(Fc);return u<0?null:this.at(u/a,s)}applyMatrix4(e){return this.origin.applyMatrix4(e),this.direction.transformDirection(e),this}equals(e){return e.origin.equals(this.origin)&&e.direction.equals(this.direction)}clone(){return new this.constructor().copy(this)}}class Be{constructor(e,t,n,r,s,a,o,c,l,u,f,h,d,g,v,m){Be.prototype.isMatrix4=!0,this.elements=[1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1],e!==void 0&&this.set(e,t,n,r,s,a,o,c,l,u,f,h,d,g,v,m)}set(e,t,n,r,s,a,o,c,l,u,f,h,d,g,v,m){const p=this.elements;return p[0]=e,p[4]=t,p[8]=n,p[12]=r,p[1]=s,p[5]=a,p[9]=o,p[13]=c,p[2]=l,p[6]=u,p[10]=f,p[14]=h,p[3]=d,p[7]=g,p[11]=v,p[15]=m,this}identity(){return this.set(1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1),this}clone(){return new Be().fromArray(this.elements)}copy(e){const t=this.elements,n=e.elements;return t[0]=n[0],t[1]=n[1],t[2]=n[2],t[3]=n[3],t[4]=n[4],t[5]=n[5],t[6]=n[6],t[7]=n[7],t[8]=n[8],t[9]=n[9],t[10]=n[10],t[11]=n[11],t[12]=n[12],t[13]=n[13],t[14]=n[14],t[15]=n[15],this}copyPosition(e){const t=this.elements,n=e.elements;return t[12]=n[12],t[13]=n[13],t[14]=n[14],this}setFromMatrix3(e){const t=e.elements;return this.set(t[0],t[3],t[6],0,t[1],t[4],t[7],0,t[2],t[5],t[8],0,0,0,0,1),this}extractBasis(e,t,n){return e.setFromMatrixColumn(this,0),t.setFromMatrixColumn(this,1),n.setFromMatrixColumn(this,2),this}makeBasis(e,t,n){return this.set(e.x,t.x,n.x,0,e.y,t.y,n.y,0,e.z,t.z,n.z,0,0,0,0,1),this}extractRotation(e){const t=this.elements,n=e.elements,r=1/Jr.setFromMatrixColumn(e,0).length(),s=1/Jr.setFromMatrixColumn(e,1).length(),a=1/Jr.setFromMatrixColumn(e,2).length();return t[0]=n[0]*r,t[1]=n[1]*r,t[2]=n[2]*r,t[3]=0,t[4]=n[4]*s,t[5]=n[5]*s,t[6]=n[6]*s,t[7]=0,t[8]=n[8]*a,t[9]=n[9]*a,t[10]=n[10]*a,t[11]=0,t[12]=0,t[13]=0,t[14]=0,t[15]=1,this}makeRotationFromEuler(e){const t=this.elements,n=e.x,r=e.y,s=e.z,a=Math.cos(n),o=Math.sin(n),c=Math.cos(r),l=Math.sin(r),u=Math.cos(s),f=Math.sin(s);if(e.order==="XYZ"){const h=a*u,d=a*f,g=o*u,v=o*f;t[0]=c*u,t[4]=-c*f,t[8]=l,t[1]=d+g*l,t[5]=h-v*l,t[9]=-o*c,t[2]=v-h*l,t[6]=g+d*l,t[10]=a*c}else if(e.order==="YXZ"){const h=c*u,d=c*f,g=l*u,v=l*f;t[0]=h+v*o,t[4]=g*o-d,t[8]=a*l,t[1]=a*f,t[5]=a*u,t[9]=-o,t[2]=d*o-g,t[6]=v+h*o,t[10]=a*c}else if(e.order==="ZXY"){const h=c*u,d=c*f,g=l*u,v=l*f;t[0]=h-v*o,t[4]=-a*f,t[8]=g+d*o,t[1]=d+g*o,t[5]=a*u,t[9]=v-h*o,t[2]=-a*l,t[6]=o,t[10]=a*c}else if(e.order==="ZYX"){const h=a*u,d=a*f,g=o*u,v=o*f;t[0]=c*u,t[4]=g*l-d,t[8]=h*l+v,t[1]=c*f,t[5]=v*l+h,t[9]=d*l-g,t[2]=-l,t[6]=o*c,t[10]=a*c}else if(e.order==="YZX"){const h=a*c,d=a*l,g=o*c,v=o*l;t[0]=c*u,t[4]=v-h*f,t[8]=g*f+d,t[1]=f,t[5]=a*u,t[9]=-o*u,t[2]=-l*u,t[6]=d*f+g,t[10]=h-v*f}else if(e.order==="XZY"){const h=a*c,d=a*l,g=o*c,v=o*l;t[0]=c*u,t[4]=-f,t[8]=l*u,t[1]=h*f+v,t[5]=a*u,t[9]=d*f-g,t[2]=g*f-d,t[6]=o*u,t[10]=v*f+h}return t[3]=0,t[7]=0,t[11]=0,t[12]=0,t[13]=0,t[14]=0,t[15]=1,this}makeRotationFromQuaternion(e){return this.compose(z_,e,H_)}lookAt(e,t,n){const r=this.elements;return dn.subVectors(e,t),dn.lengthSq()===0&&(dn.z=1),dn.normalize(),Gi.crossVectors(n,dn),Gi.lengthSq()===0&&(Math.abs(n.z)===1?dn.x+=1e-4:dn.z+=1e-4,dn.normalize(),Gi.crossVectors(n,dn)),Gi.normalize(),oo.crossVectors(dn,Gi),r[0]=Gi.x,r[4]=oo.x,r[8]=dn.x,r[1]=Gi.y,r[5]=oo.y,r[9]=dn.y,r[2]=Gi.z,r[6]=oo.z,r[10]=dn.z,this}multiply(e){return this.multiplyMatrices(this,e)}premultiply(e){return this.multiplyMatrices(e,this)}multiplyMatrices(e,t){const n=e.elements,r=t.elements,s=this.elements,a=n[0],o=n[4],c=n[8],l=n[12],u=n[1],f=n[5],h=n[9],d=n[13],g=n[2],v=n[6],m=n[10],p=n[14],T=n[3],S=n[7],x=n[11],w=n[15],A=r[0],R=r[4],L=r[8],E=r[12],y=r[1],P=r[5],G=r[9],U=r[13],k=r[2],W=r[6],X=r[10],$=r[14],Z=r[3],oe=r[7],de=r[11],ye=r[15];return s[0]=a*A+o*y+c*k+l*Z,s[4]=a*R+o*P+c*W+l*oe,s[8]=a*L+o*G+c*X+l*de,s[12]=a*E+o*U+c*$+l*ye,s[1]=u*A+f*y+h*k+d*Z,s[5]=u*R+f*P+h*W+d*oe,s[9]=u*L+f*G+h*X+d*de,s[13]=u*E+f*U+h*$+d*ye,s[2]=g*A+v*y+m*k+p*Z,s[6]=g*R+v*P+m*W+p*oe,s[10]=g*L+v*G+m*X+p*de,s[14]=g*E+v*U+m*$+p*ye,s[3]=T*A+S*y+x*k+w*Z,s[7]=T*R+S*P+x*W+w*oe,s[11]=T*L+S*G+x*X+w*de,s[15]=T*E+S*U+x*$+w*ye,this}multiplyScalar(e){const t=this.elements;return t[0]*=e,t[4]*=e,t[8]*=e,t[12]*=e,t[1]*=e,t[5]*=e,t[9]*=e,t[13]*=e,t[2]*=e,t[6]*=e,t[10]*=e,t[14]*=e,t[3]*=e,t[7]*=e,t[11]*=e,t[15]*=e,this}determinant(){const e=this.elements,t=e[0],n=e[4],r=e[8],s=e[12],a=e[1],o=e[5],c=e[9],l=e[13],u=e[2],f=e[6],h=e[10],d=e[14],g=e[3],v=e[7],m=e[11],p=e[15];return g*(+s*c*f-r*l*f-s*o*h+n*l*h+r*o*d-n*c*d)+v*(+t*c*d-t*l*h+s*a*h-r*a*d+r*l*u-s*c*u)+m*(+t*l*f-t*o*d-s*a*f+n*a*d+s*o*u-n*l*u)+p*(-r*o*u-t*c*f+t*o*h+r*a*f-n*a*h+n*c*u)}transpose(){const e=this.elements;let t;return t=e[1],e[1]=e[4],e[4]=t,t=e[2],e[2]=e[8],e[8]=t,t=e[6],e[6]=e[9],e[9]=t,t=e[3],e[3]=e[12],e[12]=t,t=e[7],e[7]=e[13],e[13]=t,t=e[11],e[11]=e[14],e[14]=t,this}setPosition(e,t,n){const r=this.elements;return e.isVector3?(r[12]=e.x,r[13]=e.y,r[14]=e.z):(r[12]=e,r[13]=t,r[14]=n),this}invert(){const e=this.elements,t=e[0],n=e[1],r=e[2],s=e[3],a=e[4],o=e[5],c=e[6],l=e[7],u=e[8],f=e[9],h=e[10],d=e[11],g=e[12],v=e[13],m=e[14],p=e[15],T=f*m*l-v*h*l+v*c*d-o*m*d-f*c*p+o*h*p,S=g*h*l-u*m*l-g*c*d+a*m*d+u*c*p-a*h*p,x=u*v*l-g*f*l+g*o*d-a*v*d-u*o*p+a*f*p,w=g*f*c-u*v*c-g*o*h+a*v*h+u*o*m-a*f*m,A=t*T+n*S+r*x+s*w;if(A===0)return this.set(0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);const R=1/A;return e[0]=T*R,e[1]=(v*h*s-f*m*s-v*r*d+n*m*d+f*r*p-n*h*p)*R,e[2]=(o*m*s-v*c*s+v*r*l-n*m*l-o*r*p+n*c*p)*R,e[3]=(f*c*s-o*h*s-f*r*l+n*h*l+o*r*d-n*c*d)*R,e[4]=S*R,e[5]=(u*m*s-g*h*s+g*r*d-t*m*d-u*r*p+t*h*p)*R,e[6]=(g*c*s-a*m*s-g*r*l+t*m*l+a*r*p-t*c*p)*R,e[7]=(a*h*s-u*c*s+u*r*l-t*h*l-a*r*d+t*c*d)*R,e[8]=x*R,e[9]=(g*f*s-u*v*s-g*n*d+t*v*d+u*n*p-t*f*p)*R,e[10]=(a*v*s-g*o*s+g*n*l-t*v*l-a*n*p+t*o*p)*R,e[11]=(u*o*s-a*f*s-u*n*l+t*f*l+a*n*d-t*o*d)*R,e[12]=w*R,e[13]=(u*v*r-g*f*r+g*n*h-t*v*h-u*n*m+t*f*m)*R,e[14]=(g*o*r-a*v*r-g*n*c+t*v*c+a*n*m-t*o*m)*R,e[15]=(a*f*r-u*o*r+u*n*c-t*f*c-a*n*h+t*o*h)*R,this}scale(e){const t=this.elements,n=e.x,r=e.y,s=e.z;return t[0]*=n,t[4]*=r,t[8]*=s,t[1]*=n,t[5]*=r,t[9]*=s,t[2]*=n,t[6]*=r,t[10]*=s,t[3]*=n,t[7]*=r,t[11]*=s,this}getMaxScaleOnAxis(){const e=this.elements,t=e[0]*e[0]+e[1]*e[1]+e[2]*e[2],n=e[4]*e[4]+e[5]*e[5]+e[6]*e[6],r=e[8]*e[8]+e[9]*e[9]+e[10]*e[10];return Math.sqrt(Math.max(t,n,r))}makeTranslation(e,t,n){return e.isVector3?this.set(1,0,0,e.x,0,1,0,e.y,0,0,1,e.z,0,0,0,1):this.set(1,0,0,e,0,1,0,t,0,0,1,n,0,0,0,1),this}makeRotationX(e){const t=Math.cos(e),n=Math.sin(e);return this.set(1,0,0,0,0,t,-n,0,0,n,t,0,0,0,0,1),this}makeRotationY(e){const t=Math.cos(e),n=Math.sin(e);return this.set(t,0,n,0,0,1,0,0,-n,0,t,0,0,0,0,1),this}makeRotationZ(e){const t=Math.cos(e),n=Math.sin(e);return this.set(t,-n,0,0,n,t,0,0,0,0,1,0,0,0,0,1),this}makeRotationAxis(e,t){const n=Math.cos(t),r=Math.sin(t),s=1-n,a=e.x,o=e.y,c=e.z,l=s*a,u=s*o;return this.set(l*a+n,l*o-r*c,l*c+r*o,0,l*o+r*c,u*o+n,u*c-r*a,0,l*c-r*o,u*c+r*a,s*c*c+n,0,0,0,0,1),this}makeScale(e,t,n){return this.set(e,0,0,0,0,t,0,0,0,0,n,0,0,0,0,1),this}makeShear(e,t,n,r,s,a){return this.set(1,n,s,0,e,1,a,0,t,r,1,0,0,0,0,1),this}compose(e,t,n){const r=this.elements,s=t._x,a=t._y,o=t._z,c=t._w,l=s+s,u=a+a,f=o+o,h=s*l,d=s*u,g=s*f,v=a*u,m=a*f,p=o*f,T=c*l,S=c*u,x=c*f,w=n.x,A=n.y,R=n.z;return r[0]=(1-(v+p))*w,r[1]=(d+x)*w,r[2]=(g-S)*w,r[3]=0,r[4]=(d-x)*A,r[5]=(1-(h+p))*A,r[6]=(m+T)*A,r[7]=0,r[8]=(g+S)*R,r[9]=(m-T)*R,r[10]=(1-(h+v))*R,r[11]=0,r[12]=e.x,r[13]=e.y,r[14]=e.z,r[15]=1,this}decompose(e,t,n){const r=this.elements;let s=Jr.set(r[0],r[1],r[2]).length();const a=Jr.set(r[4],r[5],r[6]).length(),o=Jr.set(r[8],r[9],r[10]).length();this.determinant()<0&&(s=-s),e.x=r[12],e.y=r[13],e.z=r[14],On.copy(this);const l=1/s,u=1/a,f=1/o;return On.elements[0]*=l,On.elements[1]*=l,On.elements[2]*=l,On.elements[4]*=u,On.elements[5]*=u,On.elements[6]*=u,On.elements[8]*=f,On.elements[9]*=f,On.elements[10]*=f,t.setFromRotationMatrix(On),n.x=s,n.y=a,n.z=o,this}makePerspective(e,t,n,r,s,a,o=Jn,c=!1){const l=this.elements,u=2*s/(t-e),f=2*s/(n-r),h=(t+e)/(t-e),d=(n+r)/(n-r);let g,v;if(c)g=s/(a-s),v=a*s/(a-s);else if(o===Jn)g=-(a+s)/(a-s),v=-2*a*s/(a-s);else if(o===eo)g=-a/(a-s),v=-a*s/(a-s);else throw new Error("THREE.Matrix4.makePerspective(): Invalid coordinate system: "+o);return l[0]=u,l[4]=0,l[8]=h,l[12]=0,l[1]=0,l[5]=f,l[9]=d,l[13]=0,l[2]=0,l[6]=0,l[10]=g,l[14]=v,l[3]=0,l[7]=0,l[11]=-1,l[15]=0,this}makeOrthographic(e,t,n,r,s,a,o=Jn,c=!1){const l=this.elements,u=2/(t-e),f=2/(n-r),h=-(t+e)/(t-e),d=-(n+r)/(n-r);let g,v;if(c)g=1/(a-s),v=a/(a-s);else if(o===Jn)g=-2/(a-s),v=-(a+s)/(a-s);else if(o===eo)g=-1/(a-s),v=-s/(a-s);else throw new Error("THREE.Matrix4.makeOrthographic(): Invalid coordinate system: "+o);return l[0]=u,l[4]=0,l[8]=0,l[12]=h,l[1]=0,l[5]=f,l[9]=0,l[13]=d,l[2]=0,l[6]=0,l[10]=g,l[14]=v,l[3]=0,l[7]=0,l[11]=0,l[15]=1,this}equals(e){const t=this.elements,n=e.elements;for(let r=0;r<16;r++)if(t[r]!==n[r])return!1;return!0}fromArray(e,t=0){for(let n=0;n<16;n++)this.elements[n]=e[n+t];return this}toArray(e=[],t=0){const n=this.elements;return e[t]=n[0],e[t+1]=n[1],e[t+2]=n[2],e[t+3]=n[3],e[t+4]=n[4],e[t+5]=n[5],e[t+6]=n[6],e[t+7]=n[7],e[t+8]=n[8],e[t+9]=n[9],e[t+10]=n[10],e[t+11]=n[11],e[t+12]=n[12],e[t+13]=n[13],e[t+14]=n[14],e[t+15]=n[15],e}}const Jr=new N,On=new Be,z_=new N(0,0,0),H_=new N(1,1,1),Gi=new N,oo=new N,dn=new N,Jh=new Be,Kh=new Bi;class Qn{constructor(e=0,t=0,n=0,r=Qn.DEFAULT_ORDER){this.isEuler=!0,this._x=e,this._y=t,this._z=n,this._order=r}get x(){return this._x}set x(e){this._x=e,this._onChangeCallback()}get y(){return this._y}set y(e){this._y=e,this._onChangeCallback()}get z(){return this._z}set z(e){this._z=e,this._onChangeCallback()}get order(){return this._order}set order(e){this._order=e,this._onChangeCallback()}set(e,t,n,r=this._order){return this._x=e,this._y=t,this._z=n,this._order=r,this._onChangeCallback(),this}clone(){return new this.constructor(this._x,this._y,this._z,this._order)}copy(e){return this._x=e._x,this._y=e._y,this._z=e._z,this._order=e._order,this._onChangeCallback(),this}setFromRotationMatrix(e,t=this._order,n=!0){const r=e.elements,s=r[0],a=r[4],o=r[8],c=r[1],l=r[5],u=r[9],f=r[2],h=r[6],d=r[10];switch(t){case"XYZ":this._y=Math.asin(ze(o,-1,1)),Math.abs(o)<.9999999?(this._x=Math.atan2(-u,d),this._z=Math.atan2(-a,s)):(this._x=Math.atan2(h,l),this._z=0);break;case"YXZ":this._x=Math.asin(-ze(u,-1,1)),Math.abs(u)<.9999999?(this._y=Math.atan2(o,d),this._z=Math.atan2(c,l)):(this._y=Math.atan2(-f,s),this._z=0);break;case"ZXY":this._x=Math.asin(ze(h,-1,1)),Math.abs(h)<.9999999?(this._y=Math.atan2(-f,d),this._z=Math.atan2(-a,l)):(this._y=0,this._z=Math.atan2(c,s));break;case"ZYX":this._y=Math.asin(-ze(f,-1,1)),Math.abs(f)<.9999999?(this._x=Math.atan2(h,d),this._z=Math.atan2(c,s)):(this._x=0,this._z=Math.atan2(-a,l));break;case"YZX":this._z=Math.asin(ze(c,-1,1)),Math.abs(c)<.9999999?(this._x=Math.atan2(-u,l),this._y=Math.atan2(-f,s)):(this._x=0,this._y=Math.atan2(o,d));break;case"XZY":this._z=Math.asin(-ze(a,-1,1)),Math.abs(a)<.9999999?(this._x=Math.atan2(h,l),this._y=Math.atan2(o,s)):(this._x=Math.atan2(-u,d),this._y=0);break;default:console.warn("THREE.Euler: .setFromRotationMatrix() encountered an unknown order: "+t)}return this._order=t,n===!0&&this._onChangeCallback(),this}setFromQuaternion(e,t,n){return Jh.makeRotationFromQuaternion(e),this.setFromRotationMatrix(Jh,t,n)}setFromVector3(e,t=this._order){return this.set(e.x,e.y,e.z,t)}reorder(e){return Kh.setFromEuler(this),this.setFromQuaternion(Kh,e)}equals(e){return e._x===this._x&&e._y===this._y&&e._z===this._z&&e._order===this._order}fromArray(e){return this._x=e[0],this._y=e[1],this._z=e[2],e[3]!==void 0&&(this._order=e[3]),this._onChangeCallback(),this}toArray(e=[],t=0){return e[t]=this._x,e[t+1]=this._y,e[t+2]=this._z,e[t+3]=this._order,e}_onChange(e){return this._onChangeCallback=e,this}_onChangeCallback(){}*[Symbol.iterator](){yield this._x,yield this._y,yield this._z,yield this._order}}Qn.DEFAULT_ORDER="XYZ";class Qh{constructor(){this.mask=1}set(e){this.mask=(1<<e|0)>>>0}enable(e){this.mask|=1<<e|0}enableAll(){this.mask=-1}toggle(e){this.mask^=1<<e|0}disable(e){this.mask&=~(1<<e|0)}disableAll(){this.mask=0}test(e){return(this.mask&e.mask)!==0}isEnabled(e){return(this.mask&(1<<e|0))!==0}}let G_=0;const $h=new N,Kr=new Bi,xi=new Be,lo=new N,na=new N,V_=new N,W_=new Bi,ed=new N(1,0,0),td=new N(0,1,0),nd=new N(0,0,1),id={type:"added"},X_={type:"removed"},Qr={type:"childadded",child:null},Bc={type:"childremoved",child:null};class ht extends Vr{constructor(){super(),this.isObject3D=!0,Object.defineProperty(this,"id",{value:G_++}),this.uuid=Ln(),this.name="",this.type="Object3D",this.parent=null,this.children=[],this.up=ht.DEFAULT_UP.clone();const e=new N,t=new Qn,n=new Bi,r=new N(1,1,1);function s(){n.setFromEuler(t,!1)}function a(){t.setFromQuaternion(n,void 0,!1)}t._onChange(s),n._onChange(a),Object.defineProperties(this,{position:{configurable:!0,enumerable:!0,value:e},rotation:{configurable:!0,enumerable:!0,value:t},quaternion:{configurable:!0,enumerable:!0,value:n},scale:{configurable:!0,enumerable:!0,value:r},modelViewMatrix:{value:new Be},normalMatrix:{value:new Fe}}),this.matrix=new Be,this.matrixWorld=new Be,this.matrixAutoUpdate=ht.DEFAULT_MATRIX_AUTO_UPDATE,this.matrixWorldAutoUpdate=ht.DEFAULT_MATRIX_WORLD_AUTO_UPDATE,this.matrixWorldNeedsUpdate=!1,this.layers=new Qh,this.visible=!0,this.castShadow=!1,this.receiveShadow=!1,this.frustumCulled=!0,this.renderOrder=0,this.animations=[],this.customDepthMaterial=void 0,this.customDistanceMaterial=void 0,this.userData={}}onBeforeShadow(){}onAfterShadow(){}onBeforeRender(){}onAfterRender(){}applyMatrix4(e){this.matrixAutoUpdate&&this.updateMatrix(),this.matrix.premultiply(e),this.matrix.decompose(this.position,this.quaternion,this.scale)}applyQuaternion(e){return this.quaternion.premultiply(e),this}setRotationFromAxisAngle(e,t){this.quaternion.setFromAxisAngle(e,t)}setRotationFromEuler(e){this.quaternion.setFromEuler(e,!0)}setRotationFromMatrix(e){this.quaternion.setFromRotationMatrix(e)}setRotationFromQuaternion(e){this.quaternion.copy(e)}rotateOnAxis(e,t){return Kr.setFromAxisAngle(e,t),this.quaternion.multiply(Kr),this}rotateOnWorldAxis(e,t){return Kr.setFromAxisAngle(e,t),this.quaternion.premultiply(Kr),this}rotateX(e){return this.rotateOnAxis(ed,e)}rotateY(e){return this.rotateOnAxis(td,e)}rotateZ(e){return this.rotateOnAxis(nd,e)}translateOnAxis(e,t){return $h.copy(e).applyQuaternion(this.quaternion),this.position.add($h.multiplyScalar(t)),this}translateX(e){return this.translateOnAxis(ed,e)}translateY(e){return this.translateOnAxis(td,e)}translateZ(e){return this.translateOnAxis(nd,e)}localToWorld(e){return this.updateWorldMatrix(!0,!1),e.applyMatrix4(this.matrixWorld)}worldToLocal(e){return this.updateWorldMatrix(!0,!1),e.applyMatrix4(xi.copy(this.matrixWorld).invert())}lookAt(e,t,n){e.isVector3?lo.copy(e):lo.set(e,t,n);const r=this.parent;this.updateWorldMatrix(!0,!1),na.setFromMatrixPosition(this.matrixWorld),this.isCamera||this.isLight?xi.lookAt(na,lo,this.up):xi.lookAt(lo,na,this.up),this.quaternion.setFromRotationMatrix(xi),r&&(xi.extractRotation(r.matrixWorld),Kr.setFromRotationMatrix(xi),this.quaternion.premultiply(Kr.invert()))}add(e){if(arguments.length>1){for(let t=0;t<arguments.length;t++)this.add(arguments[t]);return this}return e===this?(console.error("THREE.Object3D.add: object can't be added as a child of itself.",e),this):(e&&e.isObject3D?(e.removeFromParent(),e.parent=this,this.children.push(e),e.dispatchEvent(id),Qr.child=e,this.dispatchEvent(Qr),Qr.child=null):console.error("THREE.Object3D.add: object not an instance of THREE.Object3D.",e),this)}remove(e){if(arguments.length>1){for(let n=0;n<arguments.length;n++)this.remove(arguments[n]);return this}const t=this.children.indexOf(e);return t!==-1&&(e.parent=null,this.children.splice(t,1),e.dispatchEvent(X_),Bc.child=e,this.dispatchEvent(Bc),Bc.child=null),this}removeFromParent(){const e=this.parent;return e!==null&&e.remove(this),this}clear(){return this.remove(...this.children)}attach(e){return this.updateWorldMatrix(!0,!1),xi.copy(this.matrixWorld).invert(),e.parent!==null&&(e.parent.updateWorldMatrix(!0,!1),xi.multiply(e.parent.matrixWorld)),e.applyMatrix4(xi),e.removeFromParent(),e.parent=this,this.children.push(e),e.updateWorldMatrix(!1,!0),e.dispatchEvent(id),Qr.child=e,this.dispatchEvent(Qr),Qr.child=null,this}getObjectById(e){return this.getObjectByProperty("id",e)}getObjectByName(e){return this.getObjectByProperty("name",e)}getObjectByProperty(e,t){if(this[e]===t)return this;for(let n=0,r=this.children.length;n<r;n++){const a=this.children[n].getObjectByProperty(e,t);if(a!==void 0)return a}}getObjectsByProperty(e,t,n=[]){this[e]===t&&n.push(this);const r=this.children;for(let s=0,a=r.length;s<a;s++)r[s].getObjectsByProperty(e,t,n);return n}getWorldPosition(e){return this.updateWorldMatrix(!0,!1),e.setFromMatrixPosition(this.matrixWorld)}getWorldQuaternion(e){return this.updateWorldMatrix(!0,!1),this.matrixWorld.decompose(na,e,V_),e}getWorldScale(e){return this.updateWorldMatrix(!0,!1),this.matrixWorld.decompose(na,W_,e),e}getWorldDirection(e){this.updateWorldMatrix(!0,!1);const t=this.matrixWorld.elements;return e.set(t[8],t[9],t[10]).normalize()}raycast(){}traverse(e){e(this);const t=this.children;for(let n=0,r=t.length;n<r;n++)t[n].traverse(e)}traverseVisible(e){if(this.visible===!1)return;e(this);const t=this.children;for(let n=0,r=t.length;n<r;n++)t[n].traverseVisible(e)}traverseAncestors(e){const t=this.parent;t!==null&&(e(t),t.traverseAncestors(e))}updateMatrix(){this.matrix.compose(this.position,this.quaternion,this.scale),this.matrixWorldNeedsUpdate=!0}updateMatrixWorld(e){this.matrixAutoUpdate&&this.updateMatrix(),(this.matrixWorldNeedsUpdate||e)&&(this.matrixWorldAutoUpdate===!0&&(this.parent===null?this.matrixWorld.copy(this.matrix):this.matrixWorld.multiplyMatrices(this.parent.matrixWorld,this.matrix)),this.matrixWorldNeedsUpdate=!1,e=!0);const t=this.children;for(let n=0,r=t.length;n<r;n++)t[n].updateMatrixWorld(e)}updateWorldMatrix(e,t){const n=this.parent;if(e===!0&&n!==null&&n.updateWorldMatrix(!0,!1),this.matrixAutoUpdate&&this.updateMatrix(),this.matrixWorldAutoUpdate===!0&&(this.parent===null?this.matrixWorld.copy(this.matrix):this.matrixWorld.multiplyMatrices(this.parent.matrixWorld,this.matrix)),t===!0){const r=this.children;for(let s=0,a=r.length;s<a;s++)r[s].updateWorldMatrix(!1,!0)}}toJSON(e){const t=e===void 0||typeof e=="string",n={};t&&(e={geometries:{},materials:{},textures:{},images:{},shapes:{},skeletons:{},animations:{},nodes:{}},n.metadata={version:4.7,type:"Object",generator:"Object3D.toJSON"});const r={};r.uuid=this.uuid,r.type=this.type,this.name!==""&&(r.name=this.name),this.castShadow===!0&&(r.castShadow=!0),this.receiveShadow===!0&&(r.receiveShadow=!0),this.visible===!1&&(r.visible=!1),this.frustumCulled===!1&&(r.frustumCulled=!1),this.renderOrder!==0&&(r.renderOrder=this.renderOrder),Object.keys(this.userData).length>0&&(r.userData=this.userData),r.layers=this.layers.mask,r.matrix=this.matrix.toArray(),r.up=this.up.toArray(),this.matrixAutoUpdate===!1&&(r.matrixAutoUpdate=!1),this.isInstancedMesh&&(r.type="InstancedMesh",r.count=this.count,r.instanceMatrix=this.instanceMatrix.toJSON(),this.instanceColor!==null&&(r.instanceColor=this.instanceColor.toJSON())),this.isBatchedMesh&&(r.type="BatchedMesh",r.perObjectFrustumCulled=this.perObjectFrustumCulled,r.sortObjects=this.sortObjects,r.drawRanges=this._drawRanges,r.reservedRanges=this._reservedRanges,r.geometryInfo=this._geometryInfo.map(o=>({...o,boundingBox:o.boundingBox?o.boundingBox.toJSON():void 0,boundingSphere:o.boundingSphere?o.boundingSphere.toJSON():void 0})),r.instanceInfo=this._instanceInfo.map(o=>({...o})),r.availableInstanceIds=this._availableInstanceIds.slice(),r.availableGeometryIds=this._availableGeometryIds.slice(),r.nextIndexStart=this._nextIndexStart,r.nextVertexStart=this._nextVertexStart,r.geometryCount=this._geometryCount,r.maxInstanceCount=this._maxInstanceCount,r.maxVertexCount=this._maxVertexCount,r.maxIndexCount=this._maxIndexCount,r.geometryInitialized=this._geometryInitialized,r.matricesTexture=this._matricesTexture.toJSON(e),r.indirectTexture=this._indirectTexture.toJSON(e),this._colorsTexture!==null&&(r.colorsTexture=this._colorsTexture.toJSON(e)),this.boundingSphere!==null&&(r.boundingSphere=this.boundingSphere.toJSON()),this.boundingBox!==null&&(r.boundingBox=this.boundingBox.toJSON()));function s(o,c){return o[c.uuid]===void 0&&(o[c.uuid]=c.toJSON(e)),c.uuid}if(this.isScene)this.background&&(this.background.isColor?r.background=this.background.toJSON():this.background.isTexture&&(r.background=this.background.toJSON(e).uuid)),this.environment&&this.environment.isTexture&&this.environment.isRenderTargetTexture!==!0&&(r.environment=this.environment.toJSON(e).uuid);else if(this.isMesh||this.isLine||this.isPoints){r.geometry=s(e.geometries,this.geometry);const o=this.geometry.parameters;if(o!==void 0&&o.shapes!==void 0){const c=o.shapes;if(Array.isArray(c))for(let l=0,u=c.length;l<u;l++){const f=c[l];s(e.shapes,f)}else s(e.shapes,c)}}if(this.isSkinnedMesh&&(r.bindMode=this.bindMode,r.bindMatrix=this.bindMatrix.toArray(),this.skeleton!==void 0&&(s(e.skeletons,this.skeleton),r.skeleton=this.skeleton.uuid)),this.material!==void 0)if(Array.isArray(this.material)){const o=[];for(let c=0,l=this.material.length;c<l;c++)o.push(s(e.materials,this.material[c]));r.material=o}else r.material=s(e.materials,this.material);if(this.children.length>0){r.children=[];for(let o=0;o<this.children.length;o++)r.children.push(this.children[o].toJSON(e).object)}if(this.animations.length>0){r.animations=[];for(let o=0;o<this.animations.length;o++){const c=this.animations[o];r.animations.push(s(e.animations,c))}}if(t){const o=a(e.geometries),c=a(e.materials),l=a(e.textures),u=a(e.images),f=a(e.shapes),h=a(e.skeletons),d=a(e.animations),g=a(e.nodes);o.length>0&&(n.geometries=o),c.length>0&&(n.materials=c),l.length>0&&(n.textures=l),u.length>0&&(n.images=u),f.length>0&&(n.shapes=f),h.length>0&&(n.skeletons=h),d.length>0&&(n.animations=d),g.length>0&&(n.nodes=g)}return n.object=r,n;function a(o){const c=[];for(const l in o){const u=o[l];delete u.metadata,c.push(u)}return c}}clone(e){return new this.constructor().copy(this,e)}copy(e,t=!0){if(this.name=e.name,this.up.copy(e.up),this.position.copy(e.position),this.rotation.order=e.rotation.order,this.quaternion.copy(e.quaternion),this.scale.copy(e.scale),this.matrix.copy(e.matrix),this.matrixWorld.copy(e.matrixWorld),this.matrixAutoUpdate=e.matrixAutoUpdate,this.matrixWorldAutoUpdate=e.matrixWorldAutoUpdate,this.matrixWorldNeedsUpdate=e.matrixWorldNeedsUpdate,this.layers.mask=e.layers.mask,this.visible=e.visible,this.castShadow=e.castShadow,this.receiveShadow=e.receiveShadow,this.frustumCulled=e.frustumCulled,this.renderOrder=e.renderOrder,this.animations=e.animations.slice(),this.userData=JSON.parse(JSON.stringify(e.userData)),t===!0)for(let n=0;n<e.children.length;n++){const r=e.children[n];this.add(r.clone())}return this}}ht.DEFAULT_UP=new N(0,1,0),ht.DEFAULT_MATRIX_AUTO_UPDATE=!0,ht.DEFAULT_MATRIX_WORLD_AUTO_UPDATE=!0;const Fn=new N,Mi=new N,kc=new N,Si=new N,$r=new N,es=new N,rd=new N,zc=new N,Hc=new N,Gc=new N,Vc=new Qe,Wc=new Qe,Xc=new Qe;class Bn{constructor(e=new N,t=new N,n=new N){this.a=e,this.b=t,this.c=n}static getNormal(e,t,n,r){r.subVectors(n,t),Fn.subVectors(e,t),r.cross(Fn);const s=r.lengthSq();return s>0?r.multiplyScalar(1/Math.sqrt(s)):r.set(0,0,0)}static getBarycoord(e,t,n,r,s){Fn.subVectors(r,t),Mi.subVectors(n,t),kc.subVectors(e,t);const a=Fn.dot(Fn),o=Fn.dot(Mi),c=Fn.dot(kc),l=Mi.dot(Mi),u=Mi.dot(kc),f=a*l-o*o;if(f===0)return s.set(0,0,0),null;const h=1/f,d=(l*c-o*u)*h,g=(a*u-o*c)*h;return s.set(1-d-g,g,d)}static containsPoint(e,t,n,r){return this.getBarycoord(e,t,n,r,Si)===null?!1:Si.x>=0&&Si.y>=0&&Si.x+Si.y<=1}static getInterpolation(e,t,n,r,s,a,o,c){return this.getBarycoord(e,t,n,r,Si)===null?(c.x=0,c.y=0,"z"in c&&(c.z=0),"w"in c&&(c.w=0),null):(c.setScalar(0),c.addScaledVector(s,Si.x),c.addScaledVector(a,Si.y),c.addScaledVector(o,Si.z),c)}static getInterpolatedAttribute(e,t,n,r,s,a){return Vc.setScalar(0),Wc.setScalar(0),Xc.setScalar(0),Vc.fromBufferAttribute(e,t),Wc.fromBufferAttribute(e,n),Xc.fromBufferAttribute(e,r),a.setScalar(0),a.addScaledVector(Vc,s.x),a.addScaledVector(Wc,s.y),a.addScaledVector(Xc,s.z),a}static isFrontFacing(e,t,n,r){return Fn.subVectors(n,t),Mi.subVectors(e,t),Fn.cross(Mi).dot(r)<0}set(e,t,n){return this.a.copy(e),this.b.copy(t),this.c.copy(n),this}setFromPointsAndIndices(e,t,n,r){return this.a.copy(e[t]),this.b.copy(e[n]),this.c.copy(e[r]),this}setFromAttributeAndIndices(e,t,n,r){return this.a.fromBufferAttribute(e,t),this.b.fromBufferAttribute(e,n),this.c.fromBufferAttribute(e,r),this}clone(){return new this.constructor().copy(this)}copy(e){return this.a.copy(e.a),this.b.copy(e.b),this.c.copy(e.c),this}getArea(){return Fn.subVectors(this.c,this.b),Mi.subVectors(this.a,this.b),Fn.cross(Mi).length()*.5}getMidpoint(e){return e.addVectors(this.a,this.b).add(this.c).multiplyScalar(1/3)}getNormal(e){return Bn.getNormal(this.a,this.b,this.c,e)}getPlane(e){return e.setFromCoplanarPoints(this.a,this.b,this.c)}getBarycoord(e,t){return Bn.getBarycoord(e,this.a,this.b,this.c,t)}getInterpolation(e,t,n,r,s){return Bn.getInterpolation(e,this.a,this.b,this.c,t,n,r,s)}containsPoint(e){return Bn.containsPoint(e,this.a,this.b,this.c)}isFrontFacing(e){return Bn.isFrontFacing(this.a,this.b,this.c,e)}intersectsBox(e){return e.intersectsTriangle(this)}closestPointToPoint(e,t){const n=this.a,r=this.b,s=this.c;let a,o;$r.subVectors(r,n),es.subVectors(s,n),zc.subVectors(e,n);const c=$r.dot(zc),l=es.dot(zc);if(c<=0&&l<=0)return t.copy(n);Hc.subVectors(e,r);const u=$r.dot(Hc),f=es.dot(Hc);if(u>=0&&f<=u)return t.copy(r);const h=c*f-u*l;if(h<=0&&c>=0&&u<=0)return a=c/(c-u),t.copy(n).addScaledVector($r,a);Gc.subVectors(e,s);const d=$r.dot(Gc),g=es.dot(Gc);if(g>=0&&d<=g)return t.copy(s);const v=d*l-c*g;if(v<=0&&l>=0&&g<=0)return o=l/(l-g),t.copy(n).addScaledVector(es,o);const m=u*g-d*f;if(m<=0&&f-u>=0&&d-g>=0)return rd.subVectors(s,r),o=(f-u)/(f-u+(d-g)),t.copy(r).addScaledVector(rd,o);const p=1/(m+v+h);return a=v*p,o=h*p,t.copy(n).addScaledVector($r,a).addScaledVector(es,o)}equals(e){return e.a.equals(this.a)&&e.b.equals(this.b)&&e.c.equals(this.c)}}const sd={aliceblue:15792383,antiquewhite:16444375,aqua:65535,aquamarine:8388564,azure:15794175,beige:16119260,bisque:16770244,black:0,blanchedalmond:16772045,blue:255,blueviolet:9055202,brown:10824234,burlywood:14596231,cadetblue:6266528,chartreuse:8388352,chocolate:13789470,coral:16744272,cornflowerblue:6591981,cornsilk:16775388,crimson:14423100,cyan:65535,darkblue:139,darkcyan:35723,darkgoldenrod:12092939,darkgray:11119017,darkgreen:25600,darkgrey:11119017,darkkhaki:12433259,darkmagenta:9109643,darkolivegreen:5597999,darkorange:16747520,darkorchid:10040012,darkred:9109504,darksalmon:15308410,darkseagreen:9419919,darkslateblue:4734347,darkslategray:3100495,darkslategrey:3100495,darkturquoise:52945,darkviolet:9699539,deeppink:16716947,deepskyblue:49151,dimgray:6908265,dimgrey:6908265,dodgerblue:2003199,firebrick:11674146,floralwhite:16775920,forestgreen:2263842,fuchsia:16711935,gainsboro:14474460,ghostwhite:16316671,gold:16766720,goldenrod:14329120,gray:8421504,green:32768,greenyellow:11403055,grey:8421504,honeydew:15794160,hotpink:16738740,indianred:13458524,indigo:4915330,ivory:16777200,khaki:15787660,lavender:15132410,lavenderblush:16773365,lawngreen:8190976,lemonchiffon:16775885,lightblue:11393254,lightcoral:15761536,lightcyan:14745599,lightgoldenrodyellow:16448210,lightgray:13882323,lightgreen:9498256,lightgrey:13882323,lightpink:16758465,lightsalmon:16752762,lightseagreen:2142890,lightskyblue:8900346,lightslategray:7833753,lightslategrey:7833753,lightsteelblue:11584734,lightyellow:16777184,lime:65280,limegreen:3329330,linen:16445670,magenta:16711935,maroon:8388608,mediumaquamarine:6737322,mediumblue:205,mediumorchid:12211667,mediumpurple:9662683,mediumseagreen:3978097,mediumslateblue:8087790,mediumspringgreen:64154,mediumturquoise:4772300,mediumvioletred:13047173,midnightblue:1644912,mintcream:16121850,mistyrose:16770273,moccasin:16770229,navajowhite:16768685,navy:128,oldlace:16643558,olive:8421376,olivedrab:7048739,orange:16753920,orangered:16729344,orchid:14315734,palegoldenrod:15657130,palegreen:10025880,paleturquoise:11529966,palevioletred:14381203,papayawhip:16773077,peachpuff:16767673,peru:13468991,pink:16761035,plum:14524637,powderblue:11591910,purple:8388736,rebeccapurple:6697881,red:16711680,rosybrown:12357519,royalblue:4286945,saddlebrown:9127187,salmon:16416882,sandybrown:16032864,seagreen:3050327,seashell:16774638,sienna:10506797,silver:12632256,skyblue:8900331,slateblue:6970061,slategray:7372944,slategrey:7372944,snow:16775930,springgreen:65407,steelblue:4620980,tan:13808780,teal:32896,thistle:14204888,tomato:16737095,turquoise:4251856,violet:15631086,wheat:16113331,white:16777215,whitesmoke:16119285,yellow:16776960,yellowgreen:10145074},Vi={h:0,s:0,l:0},co={h:0,s:0,l:0};function Yc(i,e,t){return t<0&&(t+=1),t>1&&(t-=1),t<1/6?i+(e-i)*6*t:t<1/2?e:t<2/3?i+(e-i)*6*(2/3-t):i}class Pe{constructor(e,t,n){return this.isColor=!0,this.r=1,this.g=1,this.b=1,this.set(e,t,n)}set(e,t,n){if(t===void 0&&n===void 0){const r=e;r&&r.isColor?this.copy(r):typeof r=="number"?this.setHex(r):typeof r=="string"&&this.setStyle(r)}else this.setRGB(e,t,n);return this}setScalar(e){return this.r=e,this.g=e,this.b=e,this}setHex(e,t=Ft){return e=Math.floor(e),this.r=(e>>16&255)/255,this.g=(e>>8&255)/255,this.b=(e&255)/255,Ze.colorSpaceToWorking(this,t),this}setRGB(e,t,n,r=Ze.workingColorSpace){return this.r=e,this.g=t,this.b=n,Ze.colorSpaceToWorking(this,r),this}setHSL(e,t,n,r=Ze.workingColorSpace){if(e=wc(e,1),t=ze(t,0,1),n=ze(n,0,1),t===0)this.r=this.g=this.b=n;else{const s=n<=.5?n*(1+t):n+t-n*t,a=2*n-s;this.r=Yc(a,s,e+1/3),this.g=Yc(a,s,e),this.b=Yc(a,s,e-1/3)}return Ze.colorSpaceToWorking(this,r),this}setStyle(e,t=Ft){function n(s){s!==void 0&&parseFloat(s)<1&&console.warn("THREE.Color: Alpha component of "+e+" will be ignored.")}let r;if(r=/^(\w+)\(([^\)]*)\)/.exec(e)){let s;const a=r[1],o=r[2];switch(a){case"rgb":case"rgba":if(s=/^\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*(?:,\s*(\d*\.?\d+)\s*)?$/.exec(o))return n(s[4]),this.setRGB(Math.min(255,parseInt(s[1],10))/255,Math.min(255,parseInt(s[2],10))/255,Math.min(255,parseInt(s[3],10))/255,t);if(s=/^\s*(\d+)\%\s*,\s*(\d+)\%\s*,\s*(\d+)\%\s*(?:,\s*(\d*\.?\d+)\s*)?$/.exec(o))return n(s[4]),this.setRGB(Math.min(100,parseInt(s[1],10))/100,Math.min(100,parseInt(s[2],10))/100,Math.min(100,parseInt(s[3],10))/100,t);break;case"hsl":case"hsla":if(s=/^\s*(\d*\.?\d+)\s*,\s*(\d*\.?\d+)\%\s*,\s*(\d*\.?\d+)\%\s*(?:,\s*(\d*\.?\d+)\s*)?$/.exec(o))return n(s[4]),this.setHSL(parseFloat(s[1])/360,parseFloat(s[2])/100,parseFloat(s[3])/100,t);break;default:console.warn("THREE.Color: Unknown color model "+e)}}else if(r=/^\#([A-Fa-f\d]+)$/.exec(e)){const s=r[1],a=s.length;if(a===3)return this.setRGB(parseInt(s.charAt(0),16)/15,parseInt(s.charAt(1),16)/15,parseInt(s.charAt(2),16)/15,t);if(a===6)return this.setHex(parseInt(s,16),t);console.warn("THREE.Color: Invalid hex color "+e)}else if(e&&e.length>0)return this.setColorName(e,t);return this}setColorName(e,t=Ft){const n=sd[e.toLowerCase()];return n!==void 0?this.setHex(n,t):console.warn("THREE.Color: Unknown color "+e),this}clone(){return new this.constructor(this.r,this.g,this.b)}copy(e){return this.r=e.r,this.g=e.g,this.b=e.b,this}copySRGBToLinear(e){return this.r=mi(e.r),this.g=mi(e.g),this.b=mi(e.b),this}copyLinearToSRGB(e){return this.r=Xr(e.r),this.g=Xr(e.g),this.b=Xr(e.b),this}convertSRGBToLinear(){return this.copySRGBToLinear(this),this}convertLinearToSRGB(){return this.copyLinearToSRGB(this),this}getHex(e=Ft){return Ze.workingToColorSpace(Vt.copy(this),e),Math.round(ze(Vt.r*255,0,255))*65536+Math.round(ze(Vt.g*255,0,255))*256+Math.round(ze(Vt.b*255,0,255))}getHexString(e=Ft){return("000000"+this.getHex(e).toString(16)).slice(-6)}getHSL(e,t=Ze.workingColorSpace){Ze.workingToColorSpace(Vt.copy(this),t);const n=Vt.r,r=Vt.g,s=Vt.b,a=Math.max(n,r,s),o=Math.min(n,r,s);let c,l;const u=(o+a)/2;if(o===a)c=0,l=0;else{const f=a-o;switch(l=u<=.5?f/(a+o):f/(2-a-o),a){case n:c=(r-s)/f+(r<s?6:0);break;case r:c=(s-n)/f+2;break;case s:c=(n-r)/f+4;break}c/=6}return e.h=c,e.s=l,e.l=u,e}getRGB(e,t=Ze.workingColorSpace){return Ze.workingToColorSpace(Vt.copy(this),t),e.r=Vt.r,e.g=Vt.g,e.b=Vt.b,e}getStyle(e=Ft){Ze.workingToColorSpace(Vt.copy(this),e);const t=Vt.r,n=Vt.g,r=Vt.b;return e!==Ft?`color(${e} ${t.toFixed(3)} ${n.toFixed(3)} ${r.toFixed(3)})`:`rgb(${Math.round(t*255)},${Math.round(n*255)},${Math.round(r*255)})`}offsetHSL(e,t,n){return this.getHSL(Vi),this.setHSL(Vi.h+e,Vi.s+t,Vi.l+n)}add(e){return this.r+=e.r,this.g+=e.g,this.b+=e.b,this}addColors(e,t){return this.r=e.r+t.r,this.g=e.g+t.g,this.b=e.b+t.b,this}addScalar(e){return this.r+=e,this.g+=e,this.b+=e,this}sub(e){return this.r=Math.max(0,this.r-e.r),this.g=Math.max(0,this.g-e.g),this.b=Math.max(0,this.b-e.b),this}multiply(e){return this.r*=e.r,this.g*=e.g,this.b*=e.b,this}multiplyScalar(e){return this.r*=e,this.g*=e,this.b*=e,this}lerp(e,t){return this.r+=(e.r-this.r)*t,this.g+=(e.g-this.g)*t,this.b+=(e.b-this.b)*t,this}lerpColors(e,t,n){return this.r=e.r+(t.r-e.r)*n,this.g=e.g+(t.g-e.g)*n,this.b=e.b+(t.b-e.b)*n,this}lerpHSL(e,t){this.getHSL(Vi),e.getHSL(co);const n=Ks(Vi.h,co.h,t),r=Ks(Vi.s,co.s,t),s=Ks(Vi.l,co.l,t);return this.setHSL(n,r,s),this}setFromVector3(e){return this.r=e.x,this.g=e.y,this.b=e.z,this}applyMatrix3(e){const t=this.r,n=this.g,r=this.b,s=e.elements;return this.r=s[0]*t+s[3]*n+s[6]*r,this.g=s[1]*t+s[4]*n+s[7]*r,this.b=s[2]*t+s[5]*n+s[8]*r,this}equals(e){return e.r===this.r&&e.g===this.g&&e.b===this.b}fromArray(e,t=0){return this.r=e[t],this.g=e[t+1],this.b=e[t+2],this}toArray(e=[],t=0){return e[t]=this.r,e[t+1]=this.g,e[t+2]=this.b,e}fromBufferAttribute(e,t){return this.r=e.getX(t),this.g=e.getY(t),this.b=e.getZ(t),this}toJSON(){return this.getHex()}*[Symbol.iterator](){yield this.r,yield this.g,yield this.b}}const Vt=new Pe;Pe.NAMES=sd;let Y_=0;class kn extends Vr{constructor(){super(),this.isMaterial=!0,Object.defineProperty(this,"id",{value:Y_++}),this.uuid=Ln(),this.name="",this.type="Material",this.blending=Fr,this.side=di,this.vertexColors=!1,this.opacity=1,this.transparent=!1,this.alphaHash=!1,this.blendSrc=Dl,this.blendDst=Ll,this.blendEquation=or,this.blendSrcAlpha=null,this.blendDstAlpha=null,this.blendEquationAlpha=null,this.blendColor=new Pe(0,0,0),this.blendAlpha=0,this.depthFunc=Br,this.depthTest=!0,this.depthWrite=!0,this.stencilWriteMask=255,this.stencilFunc=zh,this.stencilRef=0,this.stencilFuncMask=255,this.stencilFail=Gr,this.stencilZFail=Gr,this.stencilZPass=Gr,this.stencilWrite=!1,this.clippingPlanes=null,this.clipIntersection=!1,this.clipShadows=!1,this.shadowSide=null,this.colorWrite=!0,this.precision=null,this.polygonOffset=!1,this.polygonOffsetFactor=0,this.polygonOffsetUnits=0,this.dithering=!1,this.alphaToCoverage=!1,this.premultipliedAlpha=!1,this.forceSinglePass=!1,this.allowOverride=!0,this.visible=!0,this.toneMapped=!0,this.userData={},this.version=0,this._alphaTest=0}get alphaTest(){return this._alphaTest}set alphaTest(e){this._alphaTest>0!=e>0&&this.version++,this._alphaTest=e}onBeforeRender(){}onBeforeCompile(){}customProgramCacheKey(){return this.onBeforeCompile.toString()}setValues(e){if(e!==void 0)for(const t in e){const n=e[t];if(n===void 0){console.warn(`THREE.Material: parameter '${t}' has value of undefined.`);continue}const r=this[t];if(r===void 0){console.warn(`THREE.Material: '${t}' is not a property of THREE.${this.type}.`);continue}r&&r.isColor?r.set(n):r&&r.isVector3&&n&&n.isVector3?r.copy(n):this[t]=n}}toJSON(e){const t=e===void 0||typeof e=="string";t&&(e={textures:{},images:{}});const n={metadata:{version:4.7,type:"Material",generator:"Material.toJSON"}};n.uuid=this.uuid,n.type=this.type,this.name!==""&&(n.name=this.name),this.color&&this.color.isColor&&(n.color=this.color.getHex()),this.roughness!==void 0&&(n.roughness=this.roughness),this.metalness!==void 0&&(n.metalness=this.metalness),this.sheen!==void 0&&(n.sheen=this.sheen),this.sheenColor&&this.sheenColor.isColor&&(n.sheenColor=this.sheenColor.getHex()),this.sheenRoughness!==void 0&&(n.sheenRoughness=this.sheenRoughness),this.emissive&&this.emissive.isColor&&(n.emissive=this.emissive.getHex()),this.emissiveIntensity!==void 0&&this.emissiveIntensity!==1&&(n.emissiveIntensity=this.emissiveIntensity),this.specular&&this.specular.isColor&&(n.specular=this.specular.getHex()),this.specularIntensity!==void 0&&(n.specularIntensity=this.specularIntensity),this.specularColor&&this.specularColor.isColor&&(n.specularColor=this.specularColor.getHex()),this.shininess!==void 0&&(n.shininess=this.shininess),this.clearcoat!==void 0&&(n.clearcoat=this.clearcoat),this.clearcoatRoughness!==void 0&&(n.clearcoatRoughness=this.clearcoatRoughness),this.clearcoatMap&&this.clearcoatMap.isTexture&&(n.clearcoatMap=this.clearcoatMap.toJSON(e).uuid),this.clearcoatRoughnessMap&&this.clearcoatRoughnessMap.isTexture&&(n.clearcoatRoughnessMap=this.clearcoatRoughnessMap.toJSON(e).uuid),this.clearcoatNormalMap&&this.clearcoatNormalMap.isTexture&&(n.clearcoatNormalMap=this.clearcoatNormalMap.toJSON(e).uuid,n.clearcoatNormalScale=this.clearcoatNormalScale.toArray()),this.sheenColorMap&&this.sheenColorMap.isTexture&&(n.sheenColorMap=this.sheenColorMap.toJSON(e).uuid),this.sheenRoughnessMap&&this.sheenRoughnessMap.isTexture&&(n.sheenRoughnessMap=this.sheenRoughnessMap.toJSON(e).uuid),this.dispersion!==void 0&&(n.dispersion=this.dispersion),this.iridescence!==void 0&&(n.iridescence=this.iridescence),this.iridescenceIOR!==void 0&&(n.iridescenceIOR=this.iridescenceIOR),this.iridescenceThicknessRange!==void 0&&(n.iridescenceThicknessRange=this.iridescenceThicknessRange),this.iridescenceMap&&this.iridescenceMap.isTexture&&(n.iridescenceMap=this.iridescenceMap.toJSON(e).uuid),this.iridescenceThicknessMap&&this.iridescenceThicknessMap.isTexture&&(n.iridescenceThicknessMap=this.iridescenceThicknessMap.toJSON(e).uuid),this.anisotropy!==void 0&&(n.anisotropy=this.anisotropy),this.anisotropyRotation!==void 0&&(n.anisotropyRotation=this.anisotropyRotation),this.anisotropyMap&&this.anisotropyMap.isTexture&&(n.anisotropyMap=this.anisotropyMap.toJSON(e).uuid),this.map&&this.map.isTexture&&(n.map=this.map.toJSON(e).uuid),this.matcap&&this.matcap.isTexture&&(n.matcap=this.matcap.toJSON(e).uuid),this.alphaMap&&this.alphaMap.isTexture&&(n.alphaMap=this.alphaMap.toJSON(e).uuid),this.lightMap&&this.lightMap.isTexture&&(n.lightMap=this.lightMap.toJSON(e).uuid,n.lightMapIntensity=this.lightMapIntensity),this.aoMap&&this.aoMap.isTexture&&(n.aoMap=this.aoMap.toJSON(e).uuid,n.aoMapIntensity=this.aoMapIntensity),this.bumpMap&&this.bumpMap.isTexture&&(n.bumpMap=this.bumpMap.toJSON(e).uuid,n.bumpScale=this.bumpScale),this.normalMap&&this.normalMap.isTexture&&(n.normalMap=this.normalMap.toJSON(e).uuid,n.normalMapType=this.normalMapType,n.normalScale=this.normalScale.toArray()),this.displacementMap&&this.displacementMap.isTexture&&(n.displacementMap=this.displacementMap.toJSON(e).uuid,n.displacementScale=this.displacementScale,n.displacementBias=this.displacementBias),this.roughnessMap&&this.roughnessMap.isTexture&&(n.roughnessMap=this.roughnessMap.toJSON(e).uuid),this.metalnessMap&&this.metalnessMap.isTexture&&(n.metalnessMap=this.metalnessMap.toJSON(e).uuid),this.emissiveMap&&this.emissiveMap.isTexture&&(n.emissiveMap=this.emissiveMap.toJSON(e).uuid),this.specularMap&&this.specularMap.isTexture&&(n.specularMap=this.specularMap.toJSON(e).uuid),this.specularIntensityMap&&this.specularIntensityMap.isTexture&&(n.specularIntensityMap=this.specularIntensityMap.toJSON(e).uuid),this.specularColorMap&&this.specularColorMap.isTexture&&(n.specularColorMap=this.specularColorMap.toJSON(e).uuid),this.envMap&&this.envMap.isTexture&&(n.envMap=this.envMap.toJSON(e).uuid,this.combine!==void 0&&(n.combine=this.combine)),this.envMapRotation!==void 0&&(n.envMapRotation=this.envMapRotation.toArray()),this.envMapIntensity!==void 0&&(n.envMapIntensity=this.envMapIntensity),this.reflectivity!==void 0&&(n.reflectivity=this.reflectivity),this.refractionRatio!==void 0&&(n.refractionRatio=this.refractionRatio),this.gradientMap&&this.gradientMap.isTexture&&(n.gradientMap=this.gradientMap.toJSON(e).uuid),this.transmission!==void 0&&(n.transmission=this.transmission),this.transmissionMap&&this.transmissionMap.isTexture&&(n.transmissionMap=this.transmissionMap.toJSON(e).uuid),this.thickness!==void 0&&(n.thickness=this.thickness),this.thicknessMap&&this.thicknessMap.isTexture&&(n.thicknessMap=this.thicknessMap.toJSON(e).uuid),this.attenuationDistance!==void 0&&this.attenuationDistance!==1/0&&(n.attenuationDistance=this.attenuationDistance),this.attenuationColor!==void 0&&(n.attenuationColor=this.attenuationColor.getHex()),this.size!==void 0&&(n.size=this.size),this.shadowSide!==null&&(n.shadowSide=this.shadowSide),this.sizeAttenuation!==void 0&&(n.sizeAttenuation=this.sizeAttenuation),this.blending!==Fr&&(n.blending=this.blending),this.side!==di&&(n.side=this.side),this.vertexColors===!0&&(n.vertexColors=!0),this.opacity<1&&(n.opacity=this.opacity),this.transparent===!0&&(n.transparent=!0),this.blendSrc!==Dl&&(n.blendSrc=this.blendSrc),this.blendDst!==Ll&&(n.blendDst=this.blendDst),this.blendEquation!==or&&(n.blendEquation=this.blendEquation),this.blendSrcAlpha!==null&&(n.blendSrcAlpha=this.blendSrcAlpha),this.blendDstAlpha!==null&&(n.blendDstAlpha=this.blendDstAlpha),this.blendEquationAlpha!==null&&(n.blendEquationAlpha=this.blendEquationAlpha),this.blendColor&&this.blendColor.isColor&&(n.blendColor=this.blendColor.getHex()),this.blendAlpha!==0&&(n.blendAlpha=this.blendAlpha),this.depthFunc!==Br&&(n.depthFunc=this.depthFunc),this.depthTest===!1&&(n.depthTest=this.depthTest),this.depthWrite===!1&&(n.depthWrite=this.depthWrite),this.colorWrite===!1&&(n.colorWrite=this.colorWrite),this.stencilWriteMask!==255&&(n.stencilWriteMask=this.stencilWriteMask),this.stencilFunc!==zh&&(n.stencilFunc=this.stencilFunc),this.stencilRef!==0&&(n.stencilRef=this.stencilRef),this.stencilFuncMask!==255&&(n.stencilFuncMask=this.stencilFuncMask),this.stencilFail!==Gr&&(n.stencilFail=this.stencilFail),this.stencilZFail!==Gr&&(n.stencilZFail=this.stencilZFail),this.stencilZPass!==Gr&&(n.stencilZPass=this.stencilZPass),this.stencilWrite===!0&&(n.stencilWrite=this.stencilWrite),this.rotation!==void 0&&this.rotation!==0&&(n.rotation=this.rotation),this.polygonOffset===!0&&(n.polygonOffset=!0),this.polygonOffsetFactor!==0&&(n.polygonOffsetFactor=this.polygonOffsetFactor),this.polygonOffsetUnits!==0&&(n.polygonOffsetUnits=this.polygonOffsetUnits),this.linewidth!==void 0&&this.linewidth!==1&&(n.linewidth=this.linewidth),this.dashSize!==void 0&&(n.dashSize=this.dashSize),this.gapSize!==void 0&&(n.gapSize=this.gapSize),this.scale!==void 0&&(n.scale=this.scale),this.dithering===!0&&(n.dithering=!0),this.alphaTest>0&&(n.alphaTest=this.alphaTest),this.alphaHash===!0&&(n.alphaHash=!0),this.alphaToCoverage===!0&&(n.alphaToCoverage=!0),this.premultipliedAlpha===!0&&(n.premultipliedAlpha=!0),this.forceSinglePass===!0&&(n.forceSinglePass=!0),this.wireframe===!0&&(n.wireframe=!0),this.wireframeLinewidth>1&&(n.wireframeLinewidth=this.wireframeLinewidth),this.wireframeLinecap!=="round"&&(n.wireframeLinecap=this.wireframeLinecap),this.wireframeLinejoin!=="round"&&(n.wireframeLinejoin=this.wireframeLinejoin),this.flatShading===!0&&(n.flatShading=!0),this.visible===!1&&(n.visible=!1),this.toneMapped===!1&&(n.toneMapped=!1),this.fog===!1&&(n.fog=!1),Object.keys(this.userData).length>0&&(n.userData=this.userData);function r(s){const a=[];for(const o in s){const c=s[o];delete c.metadata,a.push(c)}return a}if(t){const s=r(e.textures),a=r(e.images);s.length>0&&(n.textures=s),a.length>0&&(n.images=a)}return n}clone(){return new this.constructor().copy(this)}copy(e){this.name=e.name,this.blending=e.blending,this.side=e.side,this.vertexColors=e.vertexColors,this.opacity=e.opacity,this.transparent=e.transparent,this.blendSrc=e.blendSrc,this.blendDst=e.blendDst,this.blendEquation=e.blendEquation,this.blendSrcAlpha=e.blendSrcAlpha,this.blendDstAlpha=e.blendDstAlpha,this.blendEquationAlpha=e.blendEquationAlpha,this.blendColor.copy(e.blendColor),this.blendAlpha=e.blendAlpha,this.depthFunc=e.depthFunc,this.depthTest=e.depthTest,this.depthWrite=e.depthWrite,this.stencilWriteMask=e.stencilWriteMask,this.stencilFunc=e.stencilFunc,this.stencilRef=e.stencilRef,this.stencilFuncMask=e.stencilFuncMask,this.stencilFail=e.stencilFail,this.stencilZFail=e.stencilZFail,this.stencilZPass=e.stencilZPass,this.stencilWrite=e.stencilWrite;const t=e.clippingPlanes;let n=null;if(t!==null){const r=t.length;n=new Array(r);for(let s=0;s!==r;++s)n[s]=t[s].clone()}return this.clippingPlanes=n,this.clipIntersection=e.clipIntersection,this.clipShadows=e.clipShadows,this.shadowSide=e.shadowSide,this.colorWrite=e.colorWrite,this.precision=e.precision,this.polygonOffset=e.polygonOffset,this.polygonOffsetFactor=e.polygonOffsetFactor,this.polygonOffsetUnits=e.polygonOffsetUnits,this.dithering=e.dithering,this.alphaTest=e.alphaTest,this.alphaHash=e.alphaHash,this.alphaToCoverage=e.alphaToCoverage,this.premultipliedAlpha=e.premultipliedAlpha,this.forceSinglePass=e.forceSinglePass,this.visible=e.visible,this.toneMapped=e.toneMapped,this.userData=JSON.parse(JSON.stringify(e.userData)),this}dispose(){this.dispatchEvent({type:"dispose"})}set needsUpdate(e){e===!0&&this.version++}}class hr extends kn{constructor(e){super(),this.isMeshBasicMaterial=!0,this.type="MeshBasicMaterial",this.color=new Pe(16777215),this.map=null,this.lightMap=null,this.lightMapIntensity=1,this.aoMap=null,this.aoMapIntensity=1,this.specularMap=null,this.alphaMap=null,this.envMap=null,this.envMapRotation=new Qn,this.combine=Th,this.reflectivity=1,this.refractionRatio=.98,this.wireframe=!1,this.wireframeLinewidth=1,this.wireframeLinecap="round",this.wireframeLinejoin="round",this.fog=!0,this.setValues(e)}copy(e){return super.copy(e),this.color.copy(e.color),this.map=e.map,this.lightMap=e.lightMap,this.lightMapIntensity=e.lightMapIntensity,this.aoMap=e.aoMap,this.aoMapIntensity=e.aoMapIntensity,this.specularMap=e.specularMap,this.alphaMap=e.alphaMap,this.envMap=e.envMap,this.envMapRotation.copy(e.envMapRotation),this.combine=e.combine,this.reflectivity=e.reflectivity,this.refractionRatio=e.refractionRatio,this.wireframe=e.wireframe,this.wireframeLinewidth=e.wireframeLinewidth,this.wireframeLinecap=e.wireframeLinecap,this.wireframeLinejoin=e.wireframeLinejoin,this.fog=e.fog,this}}const yt=new N,uo=new Xe;let j_=0;class Kt{constructor(e,t,n=!1){if(Array.isArray(e))throw new TypeError("THREE.BufferAttribute: array should be a Typed Array.");this.isBufferAttribute=!0,Object.defineProperty(this,"id",{value:j_++}),this.name="",this.array=e,this.itemSize=t,this.count=e!==void 0?e.length/t:0,this.normalized=n,this.usage=bc,this.updateRanges=[],this.gpuType=Dn,this.version=0}onUploadCallback(){}set needsUpdate(e){e===!0&&this.version++}setUsage(e){return this.usage=e,this}addUpdateRange(e,t){this.updateRanges.push({start:e,count:t})}clearUpdateRanges(){this.updateRanges.length=0}copy(e){return this.name=e.name,this.array=new e.array.constructor(e.array),this.itemSize=e.itemSize,this.count=e.count,this.normalized=e.normalized,this.usage=e.usage,this.gpuType=e.gpuType,this}copyAt(e,t,n){e*=this.itemSize,n*=t.itemSize;for(let r=0,s=this.itemSize;r<s;r++)this.array[e+r]=t.array[n+r];return this}copyArray(e){return this.array.set(e),this}applyMatrix3(e){if(this.itemSize===2)for(let t=0,n=this.count;t<n;t++)uo.fromBufferAttribute(this,t),uo.applyMatrix3(e),this.setXY(t,uo.x,uo.y);else if(this.itemSize===3)for(let t=0,n=this.count;t<n;t++)yt.fromBufferAttribute(this,t),yt.applyMatrix3(e),this.setXYZ(t,yt.x,yt.y,yt.z);return this}applyMatrix4(e){for(let t=0,n=this.count;t<n;t++)yt.fromBufferAttribute(this,t),yt.applyMatrix4(e),this.setXYZ(t,yt.x,yt.y,yt.z);return this}applyNormalMatrix(e){for(let t=0,n=this.count;t<n;t++)yt.fromBufferAttribute(this,t),yt.applyNormalMatrix(e),this.setXYZ(t,yt.x,yt.y,yt.z);return this}transformDirection(e){for(let t=0,n=this.count;t<n;t++)yt.fromBufferAttribute(this,t),yt.transformDirection(e),this.setXYZ(t,yt.x,yt.y,yt.z);return this}set(e,t=0){return this.array.set(e,t),this}getComponent(e,t){let n=this.array[e*this.itemSize+t];return this.normalized&&(n=Nn(n,this.array)),n}setComponent(e,t,n){return this.normalized&&(n=et(n,this.array)),this.array[e*this.itemSize+t]=n,this}getX(e){let t=this.array[e*this.itemSize];return this.normalized&&(t=Nn(t,this.array)),t}setX(e,t){return this.normalized&&(t=et(t,this.array)),this.array[e*this.itemSize]=t,this}getY(e){let t=this.array[e*this.itemSize+1];return this.normalized&&(t=Nn(t,this.array)),t}setY(e,t){return this.normalized&&(t=et(t,this.array)),this.array[e*this.itemSize+1]=t,this}getZ(e){let t=this.array[e*this.itemSize+2];return this.normalized&&(t=Nn(t,this.array)),t}setZ(e,t){return this.normalized&&(t=et(t,this.array)),this.array[e*this.itemSize+2]=t,this}getW(e){let t=this.array[e*this.itemSize+3];return this.normalized&&(t=Nn(t,this.array)),t}setW(e,t){return this.normalized&&(t=et(t,this.array)),this.array[e*this.itemSize+3]=t,this}setXY(e,t,n){return e*=this.itemSize,this.normalized&&(t=et(t,this.array),n=et(n,this.array)),this.array[e+0]=t,this.array[e+1]=n,this}setXYZ(e,t,n,r){return e*=this.itemSize,this.normalized&&(t=et(t,this.array),n=et(n,this.array),r=et(r,this.array)),this.array[e+0]=t,this.array[e+1]=n,this.array[e+2]=r,this}setXYZW(e,t,n,r,s){return e*=this.itemSize,this.normalized&&(t=et(t,this.array),n=et(n,this.array),r=et(r,this.array),s=et(s,this.array)),this.array[e+0]=t,this.array[e+1]=n,this.array[e+2]=r,this.array[e+3]=s,this}onUpload(e){return this.onUploadCallback=e,this}clone(){return new this.constructor(this.array,this.itemSize).copy(this)}toJSON(){const e={itemSize:this.itemSize,type:this.array.constructor.name,array:Array.from(this.array),normalized:this.normalized};return this.name!==""&&(e.name=this.name),this.usage!==bc&&(e.usage=this.usage),e}}class ad extends Kt{constructor(e,t,n){super(new Uint16Array(e),t,n)}}class od extends Kt{constructor(e,t,n){super(new Uint32Array(e),t,n)}}class Ei extends Kt{constructor(e,t,n){super(new Float32Array(e),t,n)}}let Z_=0;const yn=new Be,jc=new ht,ts=new N,pn=new gi,ia=new gi,Pt=new N;class $n extends Vr{constructor(){super(),this.isBufferGeometry=!0,Object.defineProperty(this,"id",{value:Z_++}),this.uuid=Ln(),this.name="",this.type="BufferGeometry",this.index=null,this.indirect=null,this.attributes={},this.morphAttributes={},this.morphTargetsRelative=!1,this.groups=[],this.boundingBox=null,this.boundingSphere=null,this.drawRange={start:0,count:1/0},this.userData={}}getIndex(){return this.index}setIndex(e){return Array.isArray(e)?this.index=new(Xh(e)?od:ad)(e,1):this.index=e,this}setIndirect(e){return this.indirect=e,this}getIndirect(){return this.indirect}getAttribute(e){return this.attributes[e]}setAttribute(e,t){return this.attributes[e]=t,this}deleteAttribute(e){return delete this.attributes[e],this}hasAttribute(e){return this.attributes[e]!==void 0}addGroup(e,t,n=0){this.groups.push({start:e,count:t,materialIndex:n})}clearGroups(){this.groups=[]}setDrawRange(e,t){this.drawRange.start=e,this.drawRange.count=t}applyMatrix4(e){const t=this.attributes.position;t!==void 0&&(t.applyMatrix4(e),t.needsUpdate=!0);const n=this.attributes.normal;if(n!==void 0){const s=new Fe().getNormalMatrix(e);n.applyNormalMatrix(s),n.needsUpdate=!0}const r=this.attributes.tangent;return r!==void 0&&(r.transformDirection(e),r.needsUpdate=!0),this.boundingBox!==null&&this.computeBoundingBox(),this.boundingSphere!==null&&this.computeBoundingSphere(),this}applyQuaternion(e){return yn.makeRotationFromQuaternion(e),this.applyMatrix4(yn),this}rotateX(e){return yn.makeRotationX(e),this.applyMatrix4(yn),this}rotateY(e){return yn.makeRotationY(e),this.applyMatrix4(yn),this}rotateZ(e){return yn.makeRotationZ(e),this.applyMatrix4(yn),this}translate(e,t,n){return yn.makeTranslation(e,t,n),this.applyMatrix4(yn),this}scale(e,t,n){return yn.makeScale(e,t,n),this.applyMatrix4(yn),this}lookAt(e){return jc.lookAt(e),jc.updateMatrix(),this.applyMatrix4(jc.matrix),this}center(){return this.computeBoundingBox(),this.boundingBox.getCenter(ts).negate(),this.translate(ts.x,ts.y,ts.z),this}setFromPoints(e){const t=this.getAttribute("position");if(t===void 0){const n=[];for(let r=0,s=e.length;r<s;r++){const a=e[r];n.push(a.x,a.y,a.z||0)}this.setAttribute("position",new Ei(n,3))}else{const n=Math.min(e.length,t.count);for(let r=0;r<n;r++){const s=e[r];t.setXYZ(r,s.x,s.y,s.z||0)}e.length>t.count&&console.warn("THREE.BufferGeometry: Buffer size too small for points data. Use .dispose() and create a new geometry."),t.needsUpdate=!0}return this}computeBoundingBox(){this.boundingBox===null&&(this.boundingBox=new gi);const e=this.attributes.position,t=this.morphAttributes.position;if(e&&e.isGLBufferAttribute){console.error("THREE.BufferGeometry.computeBoundingBox(): GLBufferAttribute requires a manual bounding box.",this),this.boundingBox.set(new N(-1/0,-1/0,-1/0),new N(1/0,1/0,1/0));return}if(e!==void 0){if(this.boundingBox.setFromBufferAttribute(e),t)for(let n=0,r=t.length;n<r;n++){const s=t[n];pn.setFromBufferAttribute(s),this.morphTargetsRelative?(Pt.addVectors(this.boundingBox.min,pn.min),this.boundingBox.expandByPoint(Pt),Pt.addVectors(this.boundingBox.max,pn.max),this.boundingBox.expandByPoint(Pt)):(this.boundingBox.expandByPoint(pn.min),this.boundingBox.expandByPoint(pn.max))}}else this.boundingBox.makeEmpty();(isNaN(this.boundingBox.min.x)||isNaN(this.boundingBox.min.y)||isNaN(this.boundingBox.min.z))&&console.error('THREE.BufferGeometry.computeBoundingBox(): Computed min/max have NaN values. The "position" attribute is likely to have NaN values.',this)}computeBoundingSphere(){this.boundingSphere===null&&(this.boundingSphere=new Kn);const e=this.attributes.position,t=this.morphAttributes.position;if(e&&e.isGLBufferAttribute){console.error("THREE.BufferGeometry.computeBoundingSphere(): GLBufferAttribute requires a manual bounding sphere.",this),this.boundingSphere.set(new N,1/0);return}if(e){const n=this.boundingSphere.center;if(pn.setFromBufferAttribute(e),t)for(let s=0,a=t.length;s<a;s++){const o=t[s];ia.setFromBufferAttribute(o),this.morphTargetsRelative?(Pt.addVectors(pn.min,ia.min),pn.expandByPoint(Pt),Pt.addVectors(pn.max,ia.max),pn.expandByPoint(Pt)):(pn.expandByPoint(ia.min),pn.expandByPoint(ia.max))}pn.getCenter(n);let r=0;for(let s=0,a=e.count;s<a;s++)Pt.fromBufferAttribute(e,s),r=Math.max(r,n.distanceToSquared(Pt));if(t)for(let s=0,a=t.length;s<a;s++){const o=t[s],c=this.morphTargetsRelative;for(let l=0,u=o.count;l<u;l++)Pt.fromBufferAttribute(o,l),c&&(ts.fromBufferAttribute(e,l),Pt.add(ts)),r=Math.max(r,n.distanceToSquared(Pt))}this.boundingSphere.radius=Math.sqrt(r),isNaN(this.boundingSphere.radius)&&console.error('THREE.BufferGeometry.computeBoundingSphere(): Computed radius is NaN. The "position" attribute is likely to have NaN values.',this)}}computeTangents(){const e=this.index,t=this.attributes;if(e===null||t.position===void 0||t.normal===void 0||t.uv===void 0){console.error("THREE.BufferGeometry: .computeTangents() failed. Missing required attributes (index, position, normal or uv)");return}const n=t.position,r=t.normal,s=t.uv;this.hasAttribute("tangent")===!1&&this.setAttribute("tangent",new Kt(new Float32Array(4*n.count),4));const a=this.getAttribute("tangent"),o=[],c=[];for(let L=0;L<n.count;L++)o[L]=new N,c[L]=new N;const l=new N,u=new N,f=new N,h=new Xe,d=new Xe,g=new Xe,v=new N,m=new N;function p(L,E,y){l.fromBufferAttribute(n,L),u.fromBufferAttribute(n,E),f.fromBufferAttribute(n,y),h.fromBufferAttribute(s,L),d.fromBufferAttribute(s,E),g.fromBufferAttribute(s,y),u.sub(l),f.sub(l),d.sub(h),g.sub(h);const P=1/(d.x*g.y-g.x*d.y);isFinite(P)&&(v.copy(u).multiplyScalar(g.y).addScaledVector(f,-d.y).multiplyScalar(P),m.copy(f).multiplyScalar(d.x).addScaledVector(u,-g.x).multiplyScalar(P),o[L].add(v),o[E].add(v),o[y].add(v),c[L].add(m),c[E].add(m),c[y].add(m))}let T=this.groups;T.length===0&&(T=[{start:0,count:e.count}]);for(let L=0,E=T.length;L<E;++L){const y=T[L],P=y.start,G=y.count;for(let U=P,k=P+G;U<k;U+=3)p(e.getX(U+0),e.getX(U+1),e.getX(U+2))}const S=new N,x=new N,w=new N,A=new N;function R(L){w.fromBufferAttribute(r,L),A.copy(w);const E=o[L];S.copy(E),S.sub(w.multiplyScalar(w.dot(E))).normalize(),x.crossVectors(A,E);const P=x.dot(c[L])<0?-1:1;a.setXYZW(L,S.x,S.y,S.z,P)}for(let L=0,E=T.length;L<E;++L){const y=T[L],P=y.start,G=y.count;for(let U=P,k=P+G;U<k;U+=3)R(e.getX(U+0)),R(e.getX(U+1)),R(e.getX(U+2))}}computeVertexNormals(){const e=this.index,t=this.getAttribute("position");if(t!==void 0){let n=this.getAttribute("normal");if(n===void 0)n=new Kt(new Float32Array(t.count*3),3),this.setAttribute("normal",n);else for(let h=0,d=n.count;h<d;h++)n.setXYZ(h,0,0,0);const r=new N,s=new N,a=new N,o=new N,c=new N,l=new N,u=new N,f=new N;if(e)for(let h=0,d=e.count;h<d;h+=3){const g=e.getX(h+0),v=e.getX(h+1),m=e.getX(h+2);r.fromBufferAttribute(t,g),s.fromBufferAttribute(t,v),a.fromBufferAttribute(t,m),u.subVectors(a,s),f.subVectors(r,s),u.cross(f),o.fromBufferAttribute(n,g),c.fromBufferAttribute(n,v),l.fromBufferAttribute(n,m),o.add(u),c.add(u),l.add(u),n.setXYZ(g,o.x,o.y,o.z),n.setXYZ(v,c.x,c.y,c.z),n.setXYZ(m,l.x,l.y,l.z)}else for(let h=0,d=t.count;h<d;h+=3)r.fromBufferAttribute(t,h+0),s.fromBufferAttribute(t,h+1),a.fromBufferAttribute(t,h+2),u.subVectors(a,s),f.subVectors(r,s),u.cross(f),n.setXYZ(h+0,u.x,u.y,u.z),n.setXYZ(h+1,u.x,u.y,u.z),n.setXYZ(h+2,u.x,u.y,u.z);this.normalizeNormals(),n.needsUpdate=!0}}normalizeNormals(){const e=this.attributes.normal;for(let t=0,n=e.count;t<n;t++)Pt.fromBufferAttribute(e,t),Pt.normalize(),e.setXYZ(t,Pt.x,Pt.y,Pt.z)}toNonIndexed(){function e(o,c){const l=o.array,u=o.itemSize,f=o.normalized,h=new l.constructor(c.length*u);let d=0,g=0;for(let v=0,m=c.length;v<m;v++){o.isInterleavedBufferAttribute?d=c[v]*o.data.stride+o.offset:d=c[v]*u;for(let p=0;p<u;p++)h[g++]=l[d++]}return new Kt(h,u,f)}if(this.index===null)return console.warn("THREE.BufferGeometry.toNonIndexed(): BufferGeometry is already non-indexed."),this;const t=new $n,n=this.index.array,r=this.attributes;for(const o in r){const c=r[o],l=e(c,n);t.setAttribute(o,l)}const s=this.morphAttributes;for(const o in s){const c=[],l=s[o];for(let u=0,f=l.length;u<f;u++){const h=l[u],d=e(h,n);c.push(d)}t.morphAttributes[o]=c}t.morphTargetsRelative=this.morphTargetsRelative;const a=this.groups;for(let o=0,c=a.length;o<c;o++){const l=a[o];t.addGroup(l.start,l.count,l.materialIndex)}return t}toJSON(){const e={metadata:{version:4.7,type:"BufferGeometry",generator:"BufferGeometry.toJSON"}};if(e.uuid=this.uuid,e.type=this.type,this.name!==""&&(e.name=this.name),Object.keys(this.userData).length>0&&(e.userData=this.userData),this.parameters!==void 0){const c=this.parameters;for(const l in c)c[l]!==void 0&&(e[l]=c[l]);return e}e.data={attributes:{}};const t=this.index;t!==null&&(e.data.index={type:t.array.constructor.name,array:Array.prototype.slice.call(t.array)});const n=this.attributes;for(const c in n){const l=n[c];e.data.attributes[c]=l.toJSON(e.data)}const r={};let s=!1;for(const c in this.morphAttributes){const l=this.morphAttributes[c],u=[];for(let f=0,h=l.length;f<h;f++){const d=l[f];u.push(d.toJSON(e.data))}u.length>0&&(r[c]=u,s=!0)}s&&(e.data.morphAttributes=r,e.data.morphTargetsRelative=this.morphTargetsRelative);const a=this.groups;a.length>0&&(e.data.groups=JSON.parse(JSON.stringify(a)));const o=this.boundingSphere;return o!==null&&(e.data.boundingSphere=o.toJSON()),e}clone(){return new this.constructor().copy(this)}copy(e){this.index=null,this.attributes={},this.morphAttributes={},this.groups=[],this.boundingBox=null,this.boundingSphere=null;const t={};this.name=e.name;const n=e.index;n!==null&&this.setIndex(n.clone());const r=e.attributes;for(const l in r){const u=r[l];this.setAttribute(l,u.clone(t))}const s=e.morphAttributes;for(const l in s){const u=[],f=s[l];for(let h=0,d=f.length;h<d;h++)u.push(f[h].clone(t));this.morphAttributes[l]=u}this.morphTargetsRelative=e.morphTargetsRelative;const a=e.groups;for(let l=0,u=a.length;l<u;l++){const f=a[l];this.addGroup(f.start,f.count,f.materialIndex)}const o=e.boundingBox;o!==null&&(this.boundingBox=o.clone());const c=e.boundingSphere;return c!==null&&(this.boundingSphere=c.clone()),this.drawRange.start=e.drawRange.start,this.drawRange.count=e.drawRange.count,this.userData=e.userData,this}dispose(){this.dispatchEvent({type:"dispose"})}}const ld=new Be,dr=new ao,fo=new Kn,cd=new N,ho=new N,po=new N,mo=new N,Zc=new N,go=new N,ud=new N,vo=new N;class sn extends ht{constructor(e=new $n,t=new hr){super(),this.isMesh=!0,this.type="Mesh",this.geometry=e,this.material=t,this.morphTargetDictionary=void 0,this.morphTargetInfluences=void 0,this.count=1,this.updateMorphTargets()}copy(e,t){return super.copy(e,t),e.morphTargetInfluences!==void 0&&(this.morphTargetInfluences=e.morphTargetInfluences.slice()),e.morphTargetDictionary!==void 0&&(this.morphTargetDictionary=Object.assign({},e.morphTargetDictionary)),this.material=Array.isArray(e.material)?e.material.slice():e.material,this.geometry=e.geometry,this}updateMorphTargets(){const t=this.geometry.morphAttributes,n=Object.keys(t);if(n.length>0){const r=t[n[0]];if(r!==void 0){this.morphTargetInfluences=[],this.morphTargetDictionary={};for(let s=0,a=r.length;s<a;s++){const o=r[s].name||String(s);this.morphTargetInfluences.push(0),this.morphTargetDictionary[o]=s}}}}getVertexPosition(e,t){const n=this.geometry,r=n.attributes.position,s=n.morphAttributes.position,a=n.morphTargetsRelative;t.fromBufferAttribute(r,e);const o=this.morphTargetInfluences;if(s&&o){go.set(0,0,0);for(let c=0,l=s.length;c<l;c++){const u=o[c],f=s[c];u!==0&&(Zc.fromBufferAttribute(f,e),a?go.addScaledVector(Zc,u):go.addScaledVector(Zc.sub(t),u))}t.add(go)}return t}raycast(e,t){const n=this.geometry,r=this.material,s=this.matrixWorld;r!==void 0&&(n.boundingSphere===null&&n.computeBoundingSphere(),fo.copy(n.boundingSphere),fo.applyMatrix4(s),dr.copy(e.ray).recast(e.near),!(fo.containsPoint(dr.origin)===!1&&(dr.intersectSphere(fo,cd)===null||dr.origin.distanceToSquared(cd)>(e.far-e.near)**2))&&(ld.copy(s).invert(),dr.copy(e.ray).applyMatrix4(ld),!(n.boundingBox!==null&&dr.intersectsBox(n.boundingBox)===!1)&&this._computeIntersections(e,t,dr)))}_computeIntersections(e,t,n){let r;const s=this.geometry,a=this.material,o=s.index,c=s.attributes.position,l=s.attributes.uv,u=s.attributes.uv1,f=s.attributes.normal,h=s.groups,d=s.drawRange;if(o!==null)if(Array.isArray(a))for(let g=0,v=h.length;g<v;g++){const m=h[g],p=a[m.materialIndex],T=Math.max(m.start,d.start),S=Math.min(o.count,Math.min(m.start+m.count,d.start+d.count));for(let x=T,w=S;x<w;x+=3){const A=o.getX(x),R=o.getX(x+1),L=o.getX(x+2);r=_o(this,p,e,n,l,u,f,A,R,L),r&&(r.faceIndex=Math.floor(x/3),r.face.materialIndex=m.materialIndex,t.push(r))}}else{const g=Math.max(0,d.start),v=Math.min(o.count,d.start+d.count);for(let m=g,p=v;m<p;m+=3){const T=o.getX(m),S=o.getX(m+1),x=o.getX(m+2);r=_o(this,a,e,n,l,u,f,T,S,x),r&&(r.faceIndex=Math.floor(m/3),t.push(r))}}else if(c!==void 0)if(Array.isArray(a))for(let g=0,v=h.length;g<v;g++){const m=h[g],p=a[m.materialIndex],T=Math.max(m.start,d.start),S=Math.min(c.count,Math.min(m.start+m.count,d.start+d.count));for(let x=T,w=S;x<w;x+=3){const A=x,R=x+1,L=x+2;r=_o(this,p,e,n,l,u,f,A,R,L),r&&(r.faceIndex=Math.floor(x/3),r.face.materialIndex=m.materialIndex,t.push(r))}}else{const g=Math.max(0,d.start),v=Math.min(c.count,d.start+d.count);for(let m=g,p=v;m<p;m+=3){const T=m,S=m+1,x=m+2;r=_o(this,a,e,n,l,u,f,T,S,x),r&&(r.faceIndex=Math.floor(m/3),t.push(r))}}}}function q_(i,e,t,n,r,s,a,o){let c;if(e.side===rn?c=n.intersectTriangle(a,s,r,!0,o):c=n.intersectTriangle(r,s,a,e.side===di,o),c===null)return null;vo.copy(o),vo.applyMatrix4(i.matrixWorld);const l=t.ray.origin.distanceTo(vo);return l<t.near||l>t.far?null:{distance:l,point:vo.clone(),object:i}}function _o(i,e,t,n,r,s,a,o,c,l){i.getVertexPosition(o,ho),i.getVertexPosition(c,po),i.getVertexPosition(l,mo);const u=q_(i,e,t,n,ho,po,mo,ud);if(u){const f=new N;Bn.getBarycoord(ud,ho,po,mo,f),r&&(u.uv=Bn.getInterpolatedAttribute(r,o,c,l,f,new Xe)),s&&(u.uv1=Bn.getInterpolatedAttribute(s,o,c,l,f,new Xe)),a&&(u.normal=Bn.getInterpolatedAttribute(a,o,c,l,f,new N),u.normal.dot(n.direction)>0&&u.normal.multiplyScalar(-1));const h={a:o,b:c,c:l,normal:new N,materialIndex:0};Bn.getNormal(ho,po,mo,h.normal),u.face=h,u.barycoord=f}return u}class ra extends $n{constructor(e=1,t=1,n=1,r=1,s=1,a=1){super(),this.type="BoxGeometry",this.parameters={width:e,height:t,depth:n,widthSegments:r,heightSegments:s,depthSegments:a};const o=this;r=Math.floor(r),s=Math.floor(s),a=Math.floor(a);const c=[],l=[],u=[],f=[];let h=0,d=0;g("z","y","x",-1,-1,n,t,e,a,s,0),g("z","y","x",1,-1,n,t,-e,a,s,1),g("x","z","y",1,1,e,n,t,r,a,2),g("x","z","y",1,-1,e,n,-t,r,a,3),g("x","y","z",1,-1,e,t,n,r,s,4),g("x","y","z",-1,-1,e,t,-n,r,s,5),this.setIndex(c),this.setAttribute("position",new Ei(l,3)),this.setAttribute("normal",new Ei(u,3)),this.setAttribute("uv",new Ei(f,2));function g(v,m,p,T,S,x,w,A,R,L,E){const y=x/R,P=w/L,G=x/2,U=w/2,k=A/2,W=R+1,X=L+1;let $=0,Z=0;const oe=new N;for(let de=0;de<X;de++){const ye=de*P-U;for(let Ue=0;Ue<W;Ue++){const nt=Ue*y-G;oe[v]=nt*T,oe[m]=ye*S,oe[p]=k,l.push(oe.x,oe.y,oe.z),oe[v]=0,oe[m]=0,oe[p]=A>0?1:-1,u.push(oe.x,oe.y,oe.z),f.push(Ue/R),f.push(1-de/L),$+=1}}for(let de=0;de<L;de++)for(let ye=0;ye<R;ye++){const Ue=h+ye+W*de,nt=h+ye+W*(de+1),ct=h+(ye+1)+W*(de+1),Ve=h+(ye+1)+W*de;c.push(Ue,nt,Ve),c.push(nt,ct,Ve),Z+=6}o.addGroup(d,Z,E),d+=Z,h+=$}}copy(e){return super.copy(e),this.parameters=Object.assign({},e.parameters),this}static fromJSON(e){return new ra(e.width,e.height,e.depth,e.widthSegments,e.heightSegments,e.depthSegments)}}function ns(i){const e={};for(const t in i){e[t]={};for(const n in i[t]){const r=i[t][n];r&&(r.isColor||r.isMatrix3||r.isMatrix4||r.isVector2||r.isVector3||r.isVector4||r.isTexture||r.isQuaternion)?r.isRenderTargetTexture?(console.warn("UniformsUtils: Textures of render targets cannot be cloned via cloneUniforms() or mergeUniforms()."),e[t][n]=null):e[t][n]=r.clone():Array.isArray(r)?e[t][n]=r.slice():e[t][n]=r}}return e}function Qt(i){const e={};for(let t=0;t<i.length;t++){const n=ns(i[t]);for(const r in n)e[r]=n[r]}return e}function J_(i){const e=[];for(let t=0;t<i.length;t++)e.push(i[t].clone());return e}function fd(i){const e=i.getRenderTarget();return e===null?i.outputColorSpace:e.isXRRenderTarget===!0?e.texture.colorSpace:Ze.workingColorSpace}const K_={clone:ns,merge:Qt};var Q_=`void main() {
	gl_Position = projectionMatrix * modelViewMatrix * vec4( position, 1.0 );
}`,$_=`void main() {
	gl_FragColor = vec4( 1.0, 0.0, 0.0, 1.0 );
}`;class Wi extends kn{constructor(e){super(),this.isShaderMaterial=!0,this.type="ShaderMaterial",this.defines={},this.uniforms={},this.uniformsGroups=[],this.vertexShader=Q_,this.fragmentShader=$_,this.linewidth=1,this.wireframe=!1,this.wireframeLinewidth=1,this.fog=!1,this.lights=!1,this.clipping=!1,this.forceSinglePass=!0,this.extensions={clipCullDistance:!1,multiDraw:!1},this.defaultAttributeValues={color:[1,1,1],uv:[0,0],uv1:[0,0]},this.index0AttributeName=void 0,this.uniformsNeedUpdate=!1,this.glslVersion=null,e!==void 0&&this.setValues(e)}copy(e){return super.copy(e),this.fragmentShader=e.fragmentShader,this.vertexShader=e.vertexShader,this.uniforms=ns(e.uniforms),this.uniformsGroups=J_(e.uniformsGroups),this.defines=Object.assign({},e.defines),this.wireframe=e.wireframe,this.wireframeLinewidth=e.wireframeLinewidth,this.fog=e.fog,this.lights=e.lights,this.clipping=e.clipping,this.extensions=Object.assign({},e.extensions),this.glslVersion=e.glslVersion,this}toJSON(e){const t=super.toJSON(e);t.glslVersion=this.glslVersion,t.uniforms={};for(const r in this.uniforms){const a=this.uniforms[r].value;a&&a.isTexture?t.uniforms[r]={type:"t",value:a.toJSON(e).uuid}:a&&a.isColor?t.uniforms[r]={type:"c",value:a.getHex()}:a&&a.isVector2?t.uniforms[r]={type:"v2",value:a.toArray()}:a&&a.isVector3?t.uniforms[r]={type:"v3",value:a.toArray()}:a&&a.isVector4?t.uniforms[r]={type:"v4",value:a.toArray()}:a&&a.isMatrix3?t.uniforms[r]={type:"m3",value:a.toArray()}:a&&a.isMatrix4?t.uniforms[r]={type:"m4",value:a.toArray()}:t.uniforms[r]={value:a}}Object.keys(this.defines).length>0&&(t.defines=this.defines),t.vertexShader=this.vertexShader,t.fragmentShader=this.fragmentShader,t.lights=this.lights,t.clipping=this.clipping;const n={};for(const r in this.extensions)this.extensions[r]===!0&&(n[r]=!0);return Object.keys(n).length>0&&(t.extensions=n),t}}class hd extends ht{constructor(){super(),this.isCamera=!0,this.type="Camera",this.matrixWorldInverse=new Be,this.projectionMatrix=new Be,this.projectionMatrixInverse=new Be,this.coordinateSystem=Jn,this._reversedDepth=!1}get reversedDepth(){return this._reversedDepth}copy(e,t){return super.copy(e,t),this.matrixWorldInverse.copy(e.matrixWorldInverse),this.projectionMatrix.copy(e.projectionMatrix),this.projectionMatrixInverse.copy(e.projectionMatrixInverse),this.coordinateSystem=e.coordinateSystem,this}getWorldDirection(e){return super.getWorldDirection(e).negate()}updateMatrixWorld(e){super.updateMatrixWorld(e),this.matrixWorldInverse.copy(this.matrixWorld).invert()}updateWorldMatrix(e,t){super.updateWorldMatrix(e,t),this.matrixWorldInverse.copy(this.matrixWorld).invert()}clone(){return new this.constructor().copy(this)}}const Xi=new N,dd=new Xe,pd=new Xe;class an extends hd{constructor(e=50,t=1,n=.1,r=2e3){super(),this.isPerspectiveCamera=!0,this.type="PerspectiveCamera",this.fov=e,this.zoom=1,this.near=n,this.far=r,this.focus=10,this.aspect=t,this.view=null,this.filmGauge=35,this.filmOffset=0,this.updateProjectionMatrix()}copy(e,t){return super.copy(e,t),this.fov=e.fov,this.zoom=e.zoom,this.near=e.near,this.far=e.far,this.focus=e.focus,this.aspect=e.aspect,this.view=e.view===null?null:Object.assign({},e.view),this.filmGauge=e.filmGauge,this.filmOffset=e.filmOffset,this}setFocalLength(e){const t=.5*this.getFilmHeight()/e;this.fov=Wr*2*Math.atan(t),this.updateProjectionMatrix()}getFocalLength(){const e=Math.tan(Js*.5*this.fov);return .5*this.getFilmHeight()/e}getEffectiveFOV(){return Wr*2*Math.atan(Math.tan(Js*.5*this.fov)/this.zoom)}getFilmWidth(){return this.filmGauge*Math.min(this.aspect,1)}getFilmHeight(){return this.filmGauge/Math.max(this.aspect,1)}getViewBounds(e,t,n){Xi.set(-1,-1,.5).applyMatrix4(this.projectionMatrixInverse),t.set(Xi.x,Xi.y).multiplyScalar(-e/Xi.z),Xi.set(1,1,.5).applyMatrix4(this.projectionMatrixInverse),n.set(Xi.x,Xi.y).multiplyScalar(-e/Xi.z)}getViewSize(e,t){return this.getViewBounds(e,dd,pd),t.subVectors(pd,dd)}setViewOffset(e,t,n,r,s,a){this.aspect=e/t,this.view===null&&(this.view={enabled:!0,fullWidth:1,fullHeight:1,offsetX:0,offsetY:0,width:1,height:1}),this.view.enabled=!0,this.view.fullWidth=e,this.view.fullHeight=t,this.view.offsetX=n,this.view.offsetY=r,this.view.width=s,this.view.height=a,this.updateProjectionMatrix()}clearViewOffset(){this.view!==null&&(this.view.enabled=!1),this.updateProjectionMatrix()}updateProjectionMatrix(){const e=this.near;let t=e*Math.tan(Js*.5*this.fov)/this.zoom,n=2*t,r=this.aspect*n,s=-.5*r;const a=this.view;if(this.view!==null&&this.view.enabled){const c=a.fullWidth,l=a.fullHeight;s+=a.offsetX*r/c,t-=a.offsetY*n/l,r*=a.width/c,n*=a.height/l}const o=this.filmOffset;o!==0&&(s+=e*o/this.getFilmWidth()),this.projectionMatrix.makePerspective(s,s+r,t,t-n,e,this.far,this.coordinateSystem,this.reversedDepth),this.projectionMatrixInverse.copy(this.projectionMatrix).invert()}toJSON(e){const t=super.toJSON(e);return t.object.fov=this.fov,t.object.zoom=this.zoom,t.object.near=this.near,t.object.far=this.far,t.object.focus=this.focus,t.object.aspect=this.aspect,this.view!==null&&(t.object.view=Object.assign({},this.view)),t.object.filmGauge=this.filmGauge,t.object.filmOffset=this.filmOffset,t}}const is=-90,rs=1;class e0 extends ht{constructor(e,t,n){super(),this.type="CubeCamera",this.renderTarget=n,this.coordinateSystem=null,this.activeMipmapLevel=0;const r=new an(is,rs,e,t);r.layers=this.layers,this.add(r);const s=new an(is,rs,e,t);s.layers=this.layers,this.add(s);const a=new an(is,rs,e,t);a.layers=this.layers,this.add(a);const o=new an(is,rs,e,t);o.layers=this.layers,this.add(o);const c=new an(is,rs,e,t);c.layers=this.layers,this.add(c);const l=new an(is,rs,e,t);l.layers=this.layers,this.add(l)}updateCoordinateSystem(){const e=this.coordinateSystem,t=this.children.concat(),[n,r,s,a,o,c]=t;for(const l of t)this.remove(l);if(e===Jn)n.up.set(0,1,0),n.lookAt(1,0,0),r.up.set(0,1,0),r.lookAt(-1,0,0),s.up.set(0,0,-1),s.lookAt(0,1,0),a.up.set(0,0,1),a.lookAt(0,-1,0),o.up.set(0,1,0),o.lookAt(0,0,1),c.up.set(0,1,0),c.lookAt(0,0,-1);else if(e===eo)n.up.set(0,-1,0),n.lookAt(-1,0,0),r.up.set(0,-1,0),r.lookAt(1,0,0),s.up.set(0,0,1),s.lookAt(0,1,0),a.up.set(0,0,-1),a.lookAt(0,-1,0),o.up.set(0,-1,0),o.lookAt(0,0,1),c.up.set(0,-1,0),c.lookAt(0,0,-1);else throw new Error("THREE.CubeCamera.updateCoordinateSystem(): Invalid coordinate system: "+e);for(const l of t)this.add(l),l.updateMatrixWorld()}update(e,t){this.parent===null&&this.updateMatrixWorld();const{renderTarget:n,activeMipmapLevel:r}=this;this.coordinateSystem!==e.coordinateSystem&&(this.coordinateSystem=e.coordinateSystem,this.updateCoordinateSystem());const[s,a,o,c,l,u]=this.children,f=e.getRenderTarget(),h=e.getActiveCubeFace(),d=e.getActiveMipmapLevel(),g=e.xr.enabled;e.xr.enabled=!1;const v=n.texture.generateMipmaps;n.texture.generateMipmaps=!1,e.setRenderTarget(n,0,r),e.render(t,s),e.setRenderTarget(n,1,r),e.render(t,a),e.setRenderTarget(n,2,r),e.render(t,o),e.setRenderTarget(n,3,r),e.render(t,c),e.setRenderTarget(n,4,r),e.render(t,l),n.texture.generateMipmaps=v,e.setRenderTarget(n,5,r),e.render(t,u),e.setRenderTarget(f,h,d),e.xr.enabled=g,n.texture.needsPMREMUpdate=!0}}class md extends It{constructor(e=[],t=kr,n,r,s,a,o,c,l,u){super(e,t,n,r,s,a,o,c,l,u),this.isCubeTexture=!0,this.flipY=!1}get images(){return this.image}set images(e){this.image=e}}class t0 extends cr{constructor(e=1,t={}){super(e,e,t),this.isWebGLCubeRenderTarget=!0;const n={width:e,height:e,depth:1},r=[n,n,n,n,n,n];this.texture=new md(r),this._setTextureOptions(t),this.texture.isRenderTargetTexture=!0}fromEquirectangularTexture(e,t){this.texture.type=t.type,this.texture.colorSpace=t.colorSpace,this.texture.generateMipmaps=t.generateMipmaps,this.texture.minFilter=t.minFilter,this.texture.magFilter=t.magFilter;const n={uniforms:{tEquirect:{value:null}},vertexShader:`

				varying vec3 vWorldDirection;

				vec3 transformDirection( in vec3 dir, in mat4 matrix ) {

					return normalize( ( matrix * vec4( dir, 0.0 ) ).xyz );

				}

				void main() {

					vWorldDirection = transformDirection( position, modelMatrix );

					#include <begin_vertex>
					#include <project_vertex>

				}
			`,fragmentShader:`

				uniform sampler2D tEquirect;

				varying vec3 vWorldDirection;

				#include <common>

				void main() {

					vec3 direction = normalize( vWorldDirection );

					vec2 sampleUV = equirectUv( direction );

					gl_FragColor = texture2D( tEquirect, sampleUV );

				}
			`},r=new ra(5,5,5),s=new Wi({name:"CubemapFromEquirect",uniforms:ns(n.uniforms),vertexShader:n.vertexShader,fragmentShader:n.fragmentShader,side:rn,blending:Ni});s.uniforms.tEquirect.value=t;const a=new sn(r,s),o=t.minFilter;return t.minFilter===pi&&(t.minFilter=hn),new e0(1,10,this).update(e,a),t.minFilter=o,a.geometry.dispose(),a.material.dispose(),this}clear(e,t=!0,n=!0,r=!0){const s=e.getRenderTarget();for(let a=0;a<6;a++)e.setRenderTarget(this,a),e.clear(t,n,r);e.setRenderTarget(s)}}class yi extends ht{constructor(){super(),this.isGroup=!0,this.type="Group"}}const n0={type:"move"};class qc{constructor(){this._targetRay=null,this._grip=null,this._hand=null}getHandSpace(){return this._hand===null&&(this._hand=new yi,this._hand.matrixAutoUpdate=!1,this._hand.visible=!1,this._hand.joints={},this._hand.inputState={pinching:!1}),this._hand}getTargetRaySpace(){return this._targetRay===null&&(this._targetRay=new yi,this._targetRay.matrixAutoUpdate=!1,this._targetRay.visible=!1,this._targetRay.hasLinearVelocity=!1,this._targetRay.linearVelocity=new N,this._targetRay.hasAngularVelocity=!1,this._targetRay.angularVelocity=new N),this._targetRay}getGripSpace(){return this._grip===null&&(this._grip=new yi,this._grip.matrixAutoUpdate=!1,this._grip.visible=!1,this._grip.hasLinearVelocity=!1,this._grip.linearVelocity=new N,this._grip.hasAngularVelocity=!1,this._grip.angularVelocity=new N),this._grip}dispatchEvent(e){return this._targetRay!==null&&this._targetRay.dispatchEvent(e),this._grip!==null&&this._grip.dispatchEvent(e),this._hand!==null&&this._hand.dispatchEvent(e),this}connect(e){if(e&&e.hand){const t=this._hand;if(t)for(const n of e.hand.values())this._getHandJoint(t,n)}return this.dispatchEvent({type:"connected",data:e}),this}disconnect(e){return this.dispatchEvent({type:"disconnected",data:e}),this._targetRay!==null&&(this._targetRay.visible=!1),this._grip!==null&&(this._grip.visible=!1),this._hand!==null&&(this._hand.visible=!1),this}update(e,t,n){let r=null,s=null,a=null;const o=this._targetRay,c=this._grip,l=this._hand;if(e&&t.session.visibilityState!=="visible-blurred"){if(l&&e.hand){a=!0;for(const v of e.hand.values()){const m=t.getJointPose(v,n),p=this._getHandJoint(l,v);m!==null&&(p.matrix.fromArray(m.transform.matrix),p.matrix.decompose(p.position,p.rotation,p.scale),p.matrixWorldNeedsUpdate=!0,p.jointRadius=m.radius),p.visible=m!==null}const u=l.joints["index-finger-tip"],f=l.joints["thumb-tip"],h=u.position.distanceTo(f.position),d=.02,g=.005;l.inputState.pinching&&h>d+g?(l.inputState.pinching=!1,this.dispatchEvent({type:"pinchend",handedness:e.handedness,target:this})):!l.inputState.pinching&&h<=d-g&&(l.inputState.pinching=!0,this.dispatchEvent({type:"pinchstart",handedness:e.handedness,target:this}))}else c!==null&&e.gripSpace&&(s=t.getPose(e.gripSpace,n),s!==null&&(c.matrix.fromArray(s.transform.matrix),c.matrix.decompose(c.position,c.rotation,c.scale),c.matrixWorldNeedsUpdate=!0,s.linearVelocity?(c.hasLinearVelocity=!0,c.linearVelocity.copy(s.linearVelocity)):c.hasLinearVelocity=!1,s.angularVelocity?(c.hasAngularVelocity=!0,c.angularVelocity.copy(s.angularVelocity)):c.hasAngularVelocity=!1));o!==null&&(r=t.getPose(e.targetRaySpace,n),r===null&&s!==null&&(r=s),r!==null&&(o.matrix.fromArray(r.transform.matrix),o.matrix.decompose(o.position,o.rotation,o.scale),o.matrixWorldNeedsUpdate=!0,r.linearVelocity?(o.hasLinearVelocity=!0,o.linearVelocity.copy(r.linearVelocity)):o.hasLinearVelocity=!1,r.angularVelocity?(o.hasAngularVelocity=!0,o.angularVelocity.copy(r.angularVelocity)):o.hasAngularVelocity=!1,this.dispatchEvent(n0)))}return o!==null&&(o.visible=r!==null),c!==null&&(c.visible=s!==null),l!==null&&(l.visible=a!==null),this}_getHandJoint(e,t){if(e.joints[t.jointName]===void 0){const n=new yi;n.matrixAutoUpdate=!1,n.visible=!1,e.joints[t.jointName]=n,e.add(n)}return e.joints[t.jointName]}}class i0 extends ht{constructor(){super(),this.isScene=!0,this.type="Scene",this.background=null,this.environment=null,this.fog=null,this.backgroundBlurriness=0,this.backgroundIntensity=1,this.backgroundRotation=new Qn,this.environmentIntensity=1,this.environmentRotation=new Qn,this.overrideMaterial=null,typeof __THREE_DEVTOOLS__<"u"&&__THREE_DEVTOOLS__.dispatchEvent(new CustomEvent("observe",{detail:this}))}copy(e,t){return super.copy(e,t),e.background!==null&&(this.background=e.background.clone()),e.environment!==null&&(this.environment=e.environment.clone()),e.fog!==null&&(this.fog=e.fog.clone()),this.backgroundBlurriness=e.backgroundBlurriness,this.backgroundIntensity=e.backgroundIntensity,this.backgroundRotation.copy(e.backgroundRotation),this.environmentIntensity=e.environmentIntensity,this.environmentRotation.copy(e.environmentRotation),e.overrideMaterial!==null&&(this.overrideMaterial=e.overrideMaterial.clone()),this.matrixAutoUpdate=e.matrixAutoUpdate,this}toJSON(e){const t=super.toJSON(e);return this.fog!==null&&(t.object.fog=this.fog.toJSON()),this.backgroundBlurriness>0&&(t.object.backgroundBlurriness=this.backgroundBlurriness),this.backgroundIntensity!==1&&(t.object.backgroundIntensity=this.backgroundIntensity),t.object.backgroundRotation=this.backgroundRotation.toArray(),this.environmentIntensity!==1&&(t.object.environmentIntensity=this.environmentIntensity),t.object.environmentRotation=this.environmentRotation.toArray(),t}}class r0{constructor(e,t){this.isInterleavedBuffer=!0,this.array=e,this.stride=t,this.count=e!==void 0?e.length/t:0,this.usage=bc,this.updateRanges=[],this.version=0,this.uuid=Ln()}onUploadCallback(){}set needsUpdate(e){e===!0&&this.version++}setUsage(e){return this.usage=e,this}addUpdateRange(e,t){this.updateRanges.push({start:e,count:t})}clearUpdateRanges(){this.updateRanges.length=0}copy(e){return this.array=new e.array.constructor(e.array),this.count=e.count,this.stride=e.stride,this.usage=e.usage,this}copyAt(e,t,n){e*=this.stride,n*=t.stride;for(let r=0,s=this.stride;r<s;r++)this.array[e+r]=t.array[n+r];return this}set(e,t=0){return this.array.set(e,t),this}clone(e){e.arrayBuffers===void 0&&(e.arrayBuffers={}),this.array.buffer._uuid===void 0&&(this.array.buffer._uuid=Ln()),e.arrayBuffers[this.array.buffer._uuid]===void 0&&(e.arrayBuffers[this.array.buffer._uuid]=this.array.slice(0).buffer);const t=new this.array.constructor(e.arrayBuffers[this.array.buffer._uuid]),n=new this.constructor(t,this.stride);return n.setUsage(this.usage),n}onUpload(e){return this.onUploadCallback=e,this}toJSON(e){return e.arrayBuffers===void 0&&(e.arrayBuffers={}),this.array.buffer._uuid===void 0&&(this.array.buffer._uuid=Ln()),e.arrayBuffers[this.array.buffer._uuid]===void 0&&(e.arrayBuffers[this.array.buffer._uuid]=Array.from(new Uint32Array(this.array.buffer))),{uuid:this.uuid,buffer:this.array.buffer._uuid,type:this.array.constructor.name,stride:this.stride}}}const $t=new N;class Jc{constructor(e,t,n,r=!1){this.isInterleavedBufferAttribute=!0,this.name="",this.data=e,this.itemSize=t,this.offset=n,this.normalized=r}get count(){return this.data.count}get array(){return this.data.array}set needsUpdate(e){this.data.needsUpdate=e}applyMatrix4(e){for(let t=0,n=this.data.count;t<n;t++)$t.fromBufferAttribute(this,t),$t.applyMatrix4(e),this.setXYZ(t,$t.x,$t.y,$t.z);return this}applyNormalMatrix(e){for(let t=0,n=this.count;t<n;t++)$t.fromBufferAttribute(this,t),$t.applyNormalMatrix(e),this.setXYZ(t,$t.x,$t.y,$t.z);return this}transformDirection(e){for(let t=0,n=this.count;t<n;t++)$t.fromBufferAttribute(this,t),$t.transformDirection(e),this.setXYZ(t,$t.x,$t.y,$t.z);return this}getComponent(e,t){let n=this.array[e*this.data.stride+this.offset+t];return this.normalized&&(n=Nn(n,this.array)),n}setComponent(e,t,n){return this.normalized&&(n=et(n,this.array)),this.data.array[e*this.data.stride+this.offset+t]=n,this}setX(e,t){return this.normalized&&(t=et(t,this.array)),this.data.array[e*this.data.stride+this.offset]=t,this}setY(e,t){return this.normalized&&(t=et(t,this.array)),this.data.array[e*this.data.stride+this.offset+1]=t,this}setZ(e,t){return this.normalized&&(t=et(t,this.array)),this.data.array[e*this.data.stride+this.offset+2]=t,this}setW(e,t){return this.normalized&&(t=et(t,this.array)),this.data.array[e*this.data.stride+this.offset+3]=t,this}getX(e){let t=this.data.array[e*this.data.stride+this.offset];return this.normalized&&(t=Nn(t,this.array)),t}getY(e){let t=this.data.array[e*this.data.stride+this.offset+1];return this.normalized&&(t=Nn(t,this.array)),t}getZ(e){let t=this.data.array[e*this.data.stride+this.offset+2];return this.normalized&&(t=Nn(t,this.array)),t}getW(e){let t=this.data.array[e*this.data.stride+this.offset+3];return this.normalized&&(t=Nn(t,this.array)),t}setXY(e,t,n){return e=e*this.data.stride+this.offset,this.normalized&&(t=et(t,this.array),n=et(n,this.array)),this.data.array[e+0]=t,this.data.array[e+1]=n,this}setXYZ(e,t,n,r){return e=e*this.data.stride+this.offset,this.normalized&&(t=et(t,this.array),n=et(n,this.array),r=et(r,this.array)),this.data.array[e+0]=t,this.data.array[e+1]=n,this.data.array[e+2]=r,this}setXYZW(e,t,n,r,s){return e=e*this.data.stride+this.offset,this.normalized&&(t=et(t,this.array),n=et(n,this.array),r=et(r,this.array),s=et(s,this.array)),this.data.array[e+0]=t,this.data.array[e+1]=n,this.data.array[e+2]=r,this.data.array[e+3]=s,this}clone(e){if(e===void 0){console.log("THREE.InterleavedBufferAttribute.clone(): Cloning an interleaved buffer attribute will de-interleave buffer data.");const t=[];for(let n=0;n<this.count;n++){const r=n*this.data.stride+this.offset;for(let s=0;s<this.itemSize;s++)t.push(this.data.array[r+s])}return new Kt(new this.array.constructor(t),this.itemSize,this.normalized)}else return e.interleavedBuffers===void 0&&(e.interleavedBuffers={}),e.interleavedBuffers[this.data.uuid]===void 0&&(e.interleavedBuffers[this.data.uuid]=this.data.clone(e)),new Jc(e.interleavedBuffers[this.data.uuid],this.itemSize,this.offset,this.normalized)}toJSON(e){if(e===void 0){console.log("THREE.InterleavedBufferAttribute.toJSON(): Serializing an interleaved buffer attribute will de-interleave buffer data.");const t=[];for(let n=0;n<this.count;n++){const r=n*this.data.stride+this.offset;for(let s=0;s<this.itemSize;s++)t.push(this.data.array[r+s])}return{itemSize:this.itemSize,type:this.array.constructor.name,array:t,normalized:this.normalized}}else return e.interleavedBuffers===void 0&&(e.interleavedBuffers={}),e.interleavedBuffers[this.data.uuid]===void 0&&(e.interleavedBuffers[this.data.uuid]=this.data.toJSON(e)),{isInterleavedBufferAttribute:!0,itemSize:this.itemSize,data:this.data.uuid,offset:this.offset,normalized:this.normalized}}}const gd=new N,vd=new Qe,_d=new Qe,s0=new N,xd=new Be,xo=new N,Kc=new Kn,Md=new Be,Qc=new ao;class a0 extends sn{constructor(e,t){super(e,t),this.isSkinnedMesh=!0,this.type="SkinnedMesh",this.bindMode=Ah,this.bindMatrix=new Be,this.bindMatrixInverse=new Be,this.boundingBox=null,this.boundingSphere=null}computeBoundingBox(){const e=this.geometry;this.boundingBox===null&&(this.boundingBox=new gi),this.boundingBox.makeEmpty();const t=e.getAttribute("position");for(let n=0;n<t.count;n++)this.getVertexPosition(n,xo),this.boundingBox.expandByPoint(xo)}computeBoundingSphere(){const e=this.geometry;this.boundingSphere===null&&(this.boundingSphere=new Kn),this.boundingSphere.makeEmpty();const t=e.getAttribute("position");for(let n=0;n<t.count;n++)this.getVertexPosition(n,xo),this.boundingSphere.expandByPoint(xo)}copy(e,t){return super.copy(e,t),this.bindMode=e.bindMode,this.bindMatrix.copy(e.bindMatrix),this.bindMatrixInverse.copy(e.bindMatrixInverse),this.skeleton=e.skeleton,e.boundingBox!==null&&(this.boundingBox=e.boundingBox.clone()),e.boundingSphere!==null&&(this.boundingSphere=e.boundingSphere.clone()),this}raycast(e,t){const n=this.material,r=this.matrixWorld;n!==void 0&&(this.boundingSphere===null&&this.computeBoundingSphere(),Kc.copy(this.boundingSphere),Kc.applyMatrix4(r),e.ray.intersectsSphere(Kc)!==!1&&(Md.copy(r).invert(),Qc.copy(e.ray).applyMatrix4(Md),!(this.boundingBox!==null&&Qc.intersectsBox(this.boundingBox)===!1)&&this._computeIntersections(e,t,Qc)))}getVertexPosition(e,t){return super.getVertexPosition(e,t),this.applyBoneTransform(e,t),t}bind(e,t){this.skeleton=e,t===void 0&&(this.updateMatrixWorld(!0),this.skeleton.calculateInverses(),t=this.matrixWorld),this.bindMatrix.copy(t),this.bindMatrixInverse.copy(t).invert()}pose(){this.skeleton.pose()}normalizeSkinWeights(){const e=new Qe,t=this.geometry.attributes.skinWeight;for(let n=0,r=t.count;n<r;n++){e.fromBufferAttribute(t,n);const s=1/e.manhattanLength();s!==1/0?e.multiplyScalar(s):e.set(1,0,0,0),t.setXYZW(n,e.x,e.y,e.z,e.w)}}updateMatrixWorld(e){super.updateMatrixWorld(e),this.bindMode===Ah?this.bindMatrixInverse.copy(this.matrixWorld).invert():this.bindMode===t_?this.bindMatrixInverse.copy(this.bindMatrix).invert():console.warn("THREE.SkinnedMesh: Unrecognized bindMode: "+this.bindMode)}applyBoneTransform(e,t){const n=this.skeleton,r=this.geometry;vd.fromBufferAttribute(r.attributes.skinIndex,e),_d.fromBufferAttribute(r.attributes.skinWeight,e),gd.copy(t).applyMatrix4(this.bindMatrix),t.set(0,0,0);for(let s=0;s<4;s++){const a=_d.getComponent(s);if(a!==0){const o=vd.getComponent(s);xd.multiplyMatrices(n.bones[o].matrixWorld,n.boneInverses[o]),t.addScaledVector(s0.copy(gd).applyMatrix4(xd),a)}}return t.applyMatrix4(this.bindMatrixInverse)}}class Sd extends ht{constructor(){super(),this.isBone=!0,this.type="Bone"}}class Ed extends It{constructor(e=null,t=1,n=1,r,s,a,o,c,l=qt,u=qt,f,h){super(null,a,o,c,l,u,r,s,f,h),this.isDataTexture=!0,this.image={data:e,width:t,height:n},this.generateMipmaps=!1,this.flipY=!1,this.unpackAlignment=1}}const yd=new Be,o0=new Be;class $c{constructor(e=[],t=[]){this.uuid=Ln(),this.bones=e.slice(0),this.boneInverses=t,this.boneMatrices=null,this.boneTexture=null,this.init()}init(){const e=this.bones,t=this.boneInverses;if(this.boneMatrices=new Float32Array(e.length*16),t.length===0)this.calculateInverses();else if(e.length!==t.length){console.warn("THREE.Skeleton: Number of inverse bone matrices does not match amount of bones."),this.boneInverses=[];for(let n=0,r=this.bones.length;n<r;n++)this.boneInverses.push(new Be)}}calculateInverses(){this.boneInverses.length=0;for(let e=0,t=this.bones.length;e<t;e++){const n=new Be;this.bones[e]&&n.copy(this.bones[e].matrixWorld).invert(),this.boneInverses.push(n)}}pose(){for(let e=0,t=this.bones.length;e<t;e++){const n=this.bones[e];n&&n.matrixWorld.copy(this.boneInverses[e]).invert()}for(let e=0,t=this.bones.length;e<t;e++){const n=this.bones[e];n&&(n.parent&&n.parent.isBone?(n.matrix.copy(n.parent.matrixWorld).invert(),n.matrix.multiply(n.matrixWorld)):n.matrix.copy(n.matrixWorld),n.matrix.decompose(n.position,n.quaternion,n.scale))}}update(){const e=this.bones,t=this.boneInverses,n=this.boneMatrices,r=this.boneTexture;for(let s=0,a=e.length;s<a;s++){const o=e[s]?e[s].matrixWorld:o0;yd.multiplyMatrices(o,t[s]),yd.toArray(n,s*16)}r!==null&&(r.needsUpdate=!0)}clone(){return new $c(this.bones,this.boneInverses)}computeBoneTexture(){let e=Math.sqrt(this.bones.length*4);e=Math.ceil(e/4)*4,e=Math.max(e,4);const t=new Float32Array(e*e*4);t.set(this.boneMatrices);const n=new Ed(t,e,e,En,Dn);return n.needsUpdate=!0,this.boneMatrices=t,this.boneTexture=n,this}getBoneByName(e){for(let t=0,n=this.bones.length;t<n;t++){const r=this.bones[t];if(r.name===e)return r}}dispose(){this.boneTexture!==null&&(this.boneTexture.dispose(),this.boneTexture=null)}fromJSON(e,t){this.uuid=e.uuid;for(let n=0,r=e.bones.length;n<r;n++){const s=e.bones[n];let a=t[s];a===void 0&&(console.warn("THREE.Skeleton: No bone found with UUID:",s),a=new Sd),this.bones.push(a),this.boneInverses.push(new Be().fromArray(e.boneInverses[n]))}return this.init(),this}toJSON(){const e={metadata:{version:4.7,type:"Skeleton",generator:"Skeleton.toJSON"},bones:[],boneInverses:[]};e.uuid=this.uuid;const t=this.bones,n=this.boneInverses;for(let r=0,s=t.length;r<s;r++){const a=t[r];e.bones.push(a.uuid);const o=n[r];e.boneInverses.push(o.toArray())}return e}}class eu extends Kt{constructor(e,t,n,r=1){super(e,t,n),this.isInstancedBufferAttribute=!0,this.meshPerAttribute=r}copy(e){return super.copy(e),this.meshPerAttribute=e.meshPerAttribute,this}toJSON(){const e=super.toJSON();return e.meshPerAttribute=this.meshPerAttribute,e.isInstancedBufferAttribute=!0,e}}const ss=new Be,Td=new Be,Mo=[],Ad=new gi,l0=new Be,sa=new sn,aa=new Kn;class c0 extends sn{constructor(e,t,n){super(e,t),this.isInstancedMesh=!0,this.instanceMatrix=new eu(new Float32Array(n*16),16),this.instanceColor=null,this.morphTexture=null,this.count=n,this.boundingBox=null,this.boundingSphere=null;for(let r=0;r<n;r++)this.setMatrixAt(r,l0)}computeBoundingBox(){const e=this.geometry,t=this.count;this.boundingBox===null&&(this.boundingBox=new gi),e.boundingBox===null&&e.computeBoundingBox(),this.boundingBox.makeEmpty();for(let n=0;n<t;n++)this.getMatrixAt(n,ss),Ad.copy(e.boundingBox).applyMatrix4(ss),this.boundingBox.union(Ad)}computeBoundingSphere(){const e=this.geometry,t=this.count;this.boundingSphere===null&&(this.boundingSphere=new Kn),e.boundingSphere===null&&e.computeBoundingSphere(),this.boundingSphere.makeEmpty();for(let n=0;n<t;n++)this.getMatrixAt(n,ss),aa.copy(e.boundingSphere).applyMatrix4(ss),this.boundingSphere.union(aa)}copy(e,t){return super.copy(e,t),this.instanceMatrix.copy(e.instanceMatrix),e.morphTexture!==null&&(this.morphTexture=e.morphTexture.clone()),e.instanceColor!==null&&(this.instanceColor=e.instanceColor.clone()),this.count=e.count,e.boundingBox!==null&&(this.boundingBox=e.boundingBox.clone()),e.boundingSphere!==null&&(this.boundingSphere=e.boundingSphere.clone()),this}getColorAt(e,t){t.fromArray(this.instanceColor.array,e*3)}getMatrixAt(e,t){t.fromArray(this.instanceMatrix.array,e*16)}getMorphAt(e,t){const n=t.morphTargetInfluences,r=this.morphTexture.source.data.data,s=n.length+1,a=e*s+1;for(let o=0;o<n.length;o++)n[o]=r[a+o]}raycast(e,t){const n=this.matrixWorld,r=this.count;if(sa.geometry=this.geometry,sa.material=this.material,sa.material!==void 0&&(this.boundingSphere===null&&this.computeBoundingSphere(),aa.copy(this.boundingSphere),aa.applyMatrix4(n),e.ray.intersectsSphere(aa)!==!1))for(let s=0;s<r;s++){this.getMatrixAt(s,ss),Td.multiplyMatrices(n,ss),sa.matrixWorld=Td,sa.raycast(e,Mo);for(let a=0,o=Mo.length;a<o;a++){const c=Mo[a];c.instanceId=s,c.object=this,t.push(c)}Mo.length=0}}setColorAt(e,t){this.instanceColor===null&&(this.instanceColor=new eu(new Float32Array(this.instanceMatrix.count*3).fill(1),3)),t.toArray(this.instanceColor.array,e*3)}setMatrixAt(e,t){t.toArray(this.instanceMatrix.array,e*16)}setMorphAt(e,t){const n=t.morphTargetInfluences,r=n.length+1;this.morphTexture===null&&(this.morphTexture=new Ed(new Float32Array(r*this.count),r,this.count,Yl,Dn));const s=this.morphTexture.source.data.data;let a=0;for(let l=0;l<n.length;l++)a+=n[l];const o=this.geometry.morphTargetsRelative?1:1-a,c=r*e;s[c]=o,s.set(n,c+1)}updateMorphTargets(){}dispose(){this.dispatchEvent({type:"dispose"}),this.morphTexture!==null&&(this.morphTexture.dispose(),this.morphTexture=null)}}const tu=new N,u0=new N,f0=new Fe;class pr{constructor(e=new N(1,0,0),t=0){this.isPlane=!0,this.normal=e,this.constant=t}set(e,t){return this.normal.copy(e),this.constant=t,this}setComponents(e,t,n,r){return this.normal.set(e,t,n),this.constant=r,this}setFromNormalAndCoplanarPoint(e,t){return this.normal.copy(e),this.constant=-t.dot(this.normal),this}setFromCoplanarPoints(e,t,n){const r=tu.subVectors(n,t).cross(u0.subVectors(e,t)).normalize();return this.setFromNormalAndCoplanarPoint(r,e),this}copy(e){return this.normal.copy(e.normal),this.constant=e.constant,this}normalize(){const e=1/this.normal.length();return this.normal.multiplyScalar(e),this.constant*=e,this}negate(){return this.constant*=-1,this.normal.negate(),this}distanceToPoint(e){return this.normal.dot(e)+this.constant}distanceToSphere(e){return this.distanceToPoint(e.center)-e.radius}projectPoint(e,t){return t.copy(e).addScaledVector(this.normal,-this.distanceToPoint(e))}intersectLine(e,t){const n=e.delta(tu),r=this.normal.dot(n);if(r===0)return this.distanceToPoint(e.start)===0?t.copy(e.start):null;const s=-(e.start.dot(this.normal)+this.constant)/r;return s<0||s>1?null:t.copy(e.start).addScaledVector(n,s)}intersectsLine(e){const t=this.distanceToPoint(e.start),n=this.distanceToPoint(e.end);return t<0&&n>0||n<0&&t>0}intersectsBox(e){return e.intersectsPlane(this)}intersectsSphere(e){return e.intersectsPlane(this)}coplanarPoint(e){return e.copy(this.normal).multiplyScalar(-this.constant)}applyMatrix4(e,t){const n=t||f0.getNormalMatrix(e),r=this.coplanarPoint(tu).applyMatrix4(e),s=this.normal.applyMatrix3(n).normalize();return this.constant=-r.dot(s),this}translate(e){return this.constant-=e.dot(this.normal),this}equals(e){return e.normal.equals(this.normal)&&e.constant===this.constant}clone(){return new this.constructor().copy(this)}}const mr=new Kn,h0=new Xe(.5,.5),So=new N;class nu{constructor(e=new pr,t=new pr,n=new pr,r=new pr,s=new pr,a=new pr){this.planes=[e,t,n,r,s,a]}set(e,t,n,r,s,a){const o=this.planes;return o[0].copy(e),o[1].copy(t),o[2].copy(n),o[3].copy(r),o[4].copy(s),o[5].copy(a),this}copy(e){const t=this.planes;for(let n=0;n<6;n++)t[n].copy(e.planes[n]);return this}setFromProjectionMatrix(e,t=Jn,n=!1){const r=this.planes,s=e.elements,a=s[0],o=s[1],c=s[2],l=s[3],u=s[4],f=s[5],h=s[6],d=s[7],g=s[8],v=s[9],m=s[10],p=s[11],T=s[12],S=s[13],x=s[14],w=s[15];if(r[0].setComponents(l-a,d-u,p-g,w-T).normalize(),r[1].setComponents(l+a,d+u,p+g,w+T).normalize(),r[2].setComponents(l+o,d+f,p+v,w+S).normalize(),r[3].setComponents(l-o,d-f,p-v,w-S).normalize(),n)r[4].setComponents(c,h,m,x).normalize(),r[5].setComponents(l-c,d-h,p-m,w-x).normalize();else if(r[4].setComponents(l-c,d-h,p-m,w-x).normalize(),t===Jn)r[5].setComponents(l+c,d+h,p+m,w+x).normalize();else if(t===eo)r[5].setComponents(c,h,m,x).normalize();else throw new Error("THREE.Frustum.setFromProjectionMatrix(): Invalid coordinate system: "+t);return this}intersectsObject(e){if(e.boundingSphere!==void 0)e.boundingSphere===null&&e.computeBoundingSphere(),mr.copy(e.boundingSphere).applyMatrix4(e.matrixWorld);else{const t=e.geometry;t.boundingSphere===null&&t.computeBoundingSphere(),mr.copy(t.boundingSphere).applyMatrix4(e.matrixWorld)}return this.intersectsSphere(mr)}intersectsSprite(e){mr.center.set(0,0,0);const t=h0.distanceTo(e.center);return mr.radius=.7071067811865476+t,mr.applyMatrix4(e.matrixWorld),this.intersectsSphere(mr)}intersectsSphere(e){const t=this.planes,n=e.center,r=-e.radius;for(let s=0;s<6;s++)if(t[s].distanceToPoint(n)<r)return!1;return!0}intersectsBox(e){const t=this.planes;for(let n=0;n<6;n++){const r=t[n];if(So.x=r.normal.x>0?e.max.x:e.min.x,So.y=r.normal.y>0?e.max.y:e.min.y,So.z=r.normal.z>0?e.max.z:e.min.z,r.distanceToPoint(So)<0)return!1}return!0}containsPoint(e){const t=this.planes;for(let n=0;n<6;n++)if(t[n].distanceToPoint(e)<0)return!1;return!0}clone(){return new this.constructor().copy(this)}}class bd extends kn{constructor(e){super(),this.isLineBasicMaterial=!0,this.type="LineBasicMaterial",this.color=new Pe(16777215),this.map=null,this.linewidth=1,this.linecap="round",this.linejoin="round",this.fog=!0,this.setValues(e)}copy(e){return super.copy(e),this.color.copy(e.color),this.map=e.map,this.linewidth=e.linewidth,this.linecap=e.linecap,this.linejoin=e.linejoin,this.fog=e.fog,this}}const Eo=new N,yo=new N,wd=new Be,oa=new ao,To=new Kn,iu=new N,Rd=new N;class ru extends ht{constructor(e=new $n,t=new bd){super(),this.isLine=!0,this.type="Line",this.geometry=e,this.material=t,this.morphTargetDictionary=void 0,this.morphTargetInfluences=void 0,this.updateMorphTargets()}copy(e,t){return super.copy(e,t),this.material=Array.isArray(e.material)?e.material.slice():e.material,this.geometry=e.geometry,this}computeLineDistances(){const e=this.geometry;if(e.index===null){const t=e.attributes.position,n=[0];for(let r=1,s=t.count;r<s;r++)Eo.fromBufferAttribute(t,r-1),yo.fromBufferAttribute(t,r),n[r]=n[r-1],n[r]+=Eo.distanceTo(yo);e.setAttribute("lineDistance",new Ei(n,1))}else console.warn("THREE.Line.computeLineDistances(): Computation only possible with non-indexed BufferGeometry.");return this}raycast(e,t){const n=this.geometry,r=this.matrixWorld,s=e.params.Line.threshold,a=n.drawRange;if(n.boundingSphere===null&&n.computeBoundingSphere(),To.copy(n.boundingSphere),To.applyMatrix4(r),To.radius+=s,e.ray.intersectsSphere(To)===!1)return;wd.copy(r).invert(),oa.copy(e.ray).applyMatrix4(wd);const o=s/((this.scale.x+this.scale.y+this.scale.z)/3),c=o*o,l=this.isLineSegments?2:1,u=n.index,h=n.attributes.position;if(u!==null){const d=Math.max(0,a.start),g=Math.min(u.count,a.start+a.count);for(let v=d,m=g-1;v<m;v+=l){const p=u.getX(v),T=u.getX(v+1),S=Ao(this,e,oa,c,p,T,v);S&&t.push(S)}if(this.isLineLoop){const v=u.getX(g-1),m=u.getX(d),p=Ao(this,e,oa,c,v,m,g-1);p&&t.push(p)}}else{const d=Math.max(0,a.start),g=Math.min(h.count,a.start+a.count);for(let v=d,m=g-1;v<m;v+=l){const p=Ao(this,e,oa,c,v,v+1,v);p&&t.push(p)}if(this.isLineLoop){const v=Ao(this,e,oa,c,g-1,d,g-1);v&&t.push(v)}}}updateMorphTargets(){const t=this.geometry.morphAttributes,n=Object.keys(t);if(n.length>0){const r=t[n[0]];if(r!==void 0){this.morphTargetInfluences=[],this.morphTargetDictionary={};for(let s=0,a=r.length;s<a;s++){const o=r[s].name||String(s);this.morphTargetInfluences.push(0),this.morphTargetDictionary[o]=s}}}}}function Ao(i,e,t,n,r,s,a){const o=i.geometry.attributes.position;if(Eo.fromBufferAttribute(o,r),yo.fromBufferAttribute(o,s),t.distanceSqToSegment(Eo,yo,iu,Rd)>n)return;iu.applyMatrix4(i.matrixWorld);const l=e.ray.origin.distanceTo(iu);if(!(l<e.near||l>e.far))return{distance:l,point:Rd.clone().applyMatrix4(i.matrixWorld),index:a,face:null,faceIndex:null,barycoord:null,object:i}}const Cd=new N,Id=new N;class d0 extends ru{constructor(e,t){super(e,t),this.isLineSegments=!0,this.type="LineSegments"}computeLineDistances(){const e=this.geometry;if(e.index===null){const t=e.attributes.position,n=[];for(let r=0,s=t.count;r<s;r+=2)Cd.fromBufferAttribute(t,r),Id.fromBufferAttribute(t,r+1),n[r]=r===0?0:n[r-1],n[r+1]=n[r]+Cd.distanceTo(Id);e.setAttribute("lineDistance",new Ei(n,1))}else console.warn("THREE.LineSegments.computeLineDistances(): Computation only possible with non-indexed BufferGeometry.");return this}}class p0 extends ru{constructor(e,t){super(e,t),this.isLineLoop=!0,this.type="LineLoop"}}class Pd extends kn{constructor(e){super(),this.isPointsMaterial=!0,this.type="PointsMaterial",this.color=new Pe(16777215),this.map=null,this.alphaMap=null,this.size=1,this.sizeAttenuation=!0,this.fog=!0,this.setValues(e)}copy(e){return super.copy(e),this.color.copy(e.color),this.map=e.map,this.alphaMap=e.alphaMap,this.size=e.size,this.sizeAttenuation=e.sizeAttenuation,this.fog=e.fog,this}}const Dd=new Be,su=new ao,bo=new Kn,wo=new N;class m0 extends ht{constructor(e=new $n,t=new Pd){super(),this.isPoints=!0,this.type="Points",this.geometry=e,this.material=t,this.morphTargetDictionary=void 0,this.morphTargetInfluences=void 0,this.updateMorphTargets()}copy(e,t){return super.copy(e,t),this.material=Array.isArray(e.material)?e.material.slice():e.material,this.geometry=e.geometry,this}raycast(e,t){const n=this.geometry,r=this.matrixWorld,s=e.params.Points.threshold,a=n.drawRange;if(n.boundingSphere===null&&n.computeBoundingSphere(),bo.copy(n.boundingSphere),bo.applyMatrix4(r),bo.radius+=s,e.ray.intersectsSphere(bo)===!1)return;Dd.copy(r).invert(),su.copy(e.ray).applyMatrix4(Dd);const o=s/((this.scale.x+this.scale.y+this.scale.z)/3),c=o*o,l=n.index,f=n.attributes.position;if(l!==null){const h=Math.max(0,a.start),d=Math.min(l.count,a.start+a.count);for(let g=h,v=d;g<v;g++){const m=l.getX(g);wo.fromBufferAttribute(f,m),Ld(wo,m,c,r,e,t,this)}}else{const h=Math.max(0,a.start),d=Math.min(f.count,a.start+a.count);for(let g=h,v=d;g<v;g++)wo.fromBufferAttribute(f,g),Ld(wo,g,c,r,e,t,this)}}updateMorphTargets(){const t=this.geometry.morphAttributes,n=Object.keys(t);if(n.length>0){const r=t[n[0]];if(r!==void 0){this.morphTargetInfluences=[],this.morphTargetDictionary={};for(let s=0,a=r.length;s<a;s++){const o=r[s].name||String(s);this.morphTargetInfluences.push(0),this.morphTargetDictionary[o]=s}}}}}function Ld(i,e,t,n,r,s,a){const o=su.distanceSqToPoint(i);if(o<t){const c=new N;su.closestPointToPoint(i,c),c.applyMatrix4(n);const l=r.ray.origin.distanceTo(c);if(l<r.near||l>r.far)return;s.push({distance:l,distanceToRay:Math.sqrt(o),point:c,index:e,face:null,faceIndex:null,barycoord:null,object:a})}}class Nd extends It{constructor(e,t,n=lr,r,s,a,o=qt,c=qt,l,u=Ys,f=1){if(u!==Ys&&u!==js)throw new Error("DepthTexture format must be either THREE.DepthFormat or THREE.DepthStencilFormat");const h={width:e,height:t,depth:f};super(h,r,s,a,o,c,u,n,l),this.isDepthTexture=!0,this.flipY=!1,this.generateMipmaps=!1,this.compareFunction=null}copy(e){return super.copy(e),this.source=new Ic(Object.assign({},e.image)),this.compareFunction=e.compareFunction,this}toJSON(e){const t=super.toJSON(e);return this.compareFunction!==null&&(t.compareFunction=this.compareFunction),t}}class Ud extends It{constructor(e=null){super(),this.sourceTexture=e,this.isExternalTexture=!0}copy(e){return super.copy(e),this.sourceTexture=e.sourceTexture,this}}class la extends $n{constructor(e=1,t=1,n=1,r=1){super(),this.type="PlaneGeometry",this.parameters={width:e,height:t,widthSegments:n,heightSegments:r};const s=e/2,a=t/2,o=Math.floor(n),c=Math.floor(r),l=o+1,u=c+1,f=e/o,h=t/c,d=[],g=[],v=[],m=[];for(let p=0;p<u;p++){const T=p*h-a;for(let S=0;S<l;S++){const x=S*f-s;g.push(x,-T,0),v.push(0,0,1),m.push(S/o),m.push(1-p/c)}}for(let p=0;p<c;p++)for(let T=0;T<o;T++){const S=T+l*p,x=T+l*(p+1),w=T+1+l*(p+1),A=T+1+l*p;d.push(S,x,A),d.push(x,w,A)}this.setIndex(d),this.setAttribute("position",new Ei(g,3)),this.setAttribute("normal",new Ei(v,3)),this.setAttribute("uv",new Ei(m,2))}copy(e){return super.copy(e),this.parameters=Object.assign({},e.parameters),this}static fromJSON(e){return new la(e.width,e.height,e.widthSegments,e.heightSegments)}}class g0 extends kn{constructor(e){super(),this.isShadowMaterial=!0,this.type="ShadowMaterial",this.color=new Pe(0),this.transparent=!0,this.fog=!0,this.setValues(e)}copy(e){return super.copy(e),this.color.copy(e.color),this.fog=e.fog,this}}class Ro extends kn{constructor(e){super(),this.isMeshStandardMaterial=!0,this.type="MeshStandardMaterial",this.defines={STANDARD:""},this.color=new Pe(16777215),this.roughness=1,this.metalness=0,this.map=null,this.lightMap=null,this.lightMapIntensity=1,this.aoMap=null,this.aoMapIntensity=1,this.emissive=new Pe(0),this.emissiveIntensity=1,this.emissiveMap=null,this.bumpMap=null,this.bumpScale=1,this.normalMap=null,this.normalMapType=kh,this.normalScale=new Xe(1,1),this.displacementMap=null,this.displacementScale=1,this.displacementBias=0,this.roughnessMap=null,this.metalnessMap=null,this.alphaMap=null,this.envMap=null,this.envMapRotation=new Qn,this.envMapIntensity=1,this.wireframe=!1,this.wireframeLinewidth=1,this.wireframeLinecap="round",this.wireframeLinejoin="round",this.flatShading=!1,this.fog=!0,this.setValues(e)}copy(e){return super.copy(e),this.defines={STANDARD:""},this.color.copy(e.color),this.roughness=e.roughness,this.metalness=e.metalness,this.map=e.map,this.lightMap=e.lightMap,this.lightMapIntensity=e.lightMapIntensity,this.aoMap=e.aoMap,this.aoMapIntensity=e.aoMapIntensity,this.emissive.copy(e.emissive),this.emissiveMap=e.emissiveMap,this.emissiveIntensity=e.emissiveIntensity,this.bumpMap=e.bumpMap,this.bumpScale=e.bumpScale,this.normalMap=e.normalMap,this.normalMapType=e.normalMapType,this.normalScale.copy(e.normalScale),this.displacementMap=e.displacementMap,this.displacementScale=e.displacementScale,this.displacementBias=e.displacementBias,this.roughnessMap=e.roughnessMap,this.metalnessMap=e.metalnessMap,this.alphaMap=e.alphaMap,this.envMap=e.envMap,this.envMapRotation.copy(e.envMapRotation),this.envMapIntensity=e.envMapIntensity,this.wireframe=e.wireframe,this.wireframeLinewidth=e.wireframeLinewidth,this.wireframeLinecap=e.wireframeLinecap,this.wireframeLinejoin=e.wireframeLinejoin,this.flatShading=e.flatShading,this.fog=e.fog,this}}class ei extends Ro{constructor(e){super(),this.isMeshPhysicalMaterial=!0,this.defines={STANDARD:"",PHYSICAL:""},this.type="MeshPhysicalMaterial",this.anisotropyRotation=0,this.anisotropyMap=null,this.clearcoatMap=null,this.clearcoatRoughness=0,this.clearcoatRoughnessMap=null,this.clearcoatNormalScale=new Xe(1,1),this.clearcoatNormalMap=null,this.ior=1.5,Object.defineProperty(this,"reflectivity",{get:function(){return ze(2.5*(this.ior-1)/(this.ior+1),0,1)},set:function(t){this.ior=(1+.4*t)/(1-.4*t)}}),this.iridescenceMap=null,this.iridescenceIOR=1.3,this.iridescenceThicknessRange=[100,400],this.iridescenceThicknessMap=null,this.sheenColor=new Pe(0),this.sheenColorMap=null,this.sheenRoughness=1,this.sheenRoughnessMap=null,this.transmissionMap=null,this.thickness=0,this.thicknessMap=null,this.attenuationDistance=1/0,this.attenuationColor=new Pe(1,1,1),this.specularIntensity=1,this.specularIntensityMap=null,this.specularColor=new Pe(1,1,1),this.specularColorMap=null,this._anisotropy=0,this._clearcoat=0,this._dispersion=0,this._iridescence=0,this._sheen=0,this._transmission=0,this.setValues(e)}get anisotropy(){return this._anisotropy}set anisotropy(e){this._anisotropy>0!=e>0&&this.version++,this._anisotropy=e}get clearcoat(){return this._clearcoat}set clearcoat(e){this._clearcoat>0!=e>0&&this.version++,this._clearcoat=e}get iridescence(){return this._iridescence}set iridescence(e){this._iridescence>0!=e>0&&this.version++,this._iridescence=e}get dispersion(){return this._dispersion}set dispersion(e){this._dispersion>0!=e>0&&this.version++,this._dispersion=e}get sheen(){return this._sheen}set sheen(e){this._sheen>0!=e>0&&this.version++,this._sheen=e}get transmission(){return this._transmission}set transmission(e){this._transmission>0!=e>0&&this.version++,this._transmission=e}copy(e){return super.copy(e),this.defines={STANDARD:"",PHYSICAL:""},this.anisotropy=e.anisotropy,this.anisotropyRotation=e.anisotropyRotation,this.anisotropyMap=e.anisotropyMap,this.clearcoat=e.clearcoat,this.clearcoatMap=e.clearcoatMap,this.clearcoatRoughness=e.clearcoatRoughness,this.clearcoatRoughnessMap=e.clearcoatRoughnessMap,this.clearcoatNormalMap=e.clearcoatNormalMap,this.clearcoatNormalScale.copy(e.clearcoatNormalScale),this.dispersion=e.dispersion,this.ior=e.ior,this.iridescence=e.iridescence,this.iridescenceMap=e.iridescenceMap,this.iridescenceIOR=e.iridescenceIOR,this.iridescenceThicknessRange=[...e.iridescenceThicknessRange],this.iridescenceThicknessMap=e.iridescenceThicknessMap,this.sheen=e.sheen,this.sheenColor.copy(e.sheenColor),this.sheenColorMap=e.sheenColorMap,this.sheenRoughness=e.sheenRoughness,this.sheenRoughnessMap=e.sheenRoughnessMap,this.transmission=e.transmission,this.transmissionMap=e.transmissionMap,this.thickness=e.thickness,this.thicknessMap=e.thicknessMap,this.attenuationDistance=e.attenuationDistance,this.attenuationColor.copy(e.attenuationColor),this.specularIntensity=e.specularIntensity,this.specularIntensityMap=e.specularIntensityMap,this.specularColor.copy(e.specularColor),this.specularColorMap=e.specularColorMap,this}}class v0 extends kn{constructor(e){super(),this.isMeshDepthMaterial=!0,this.type="MeshDepthMaterial",this.depthPacking=r_,this.map=null,this.alphaMap=null,this.displacementMap=null,this.displacementScale=1,this.displacementBias=0,this.wireframe=!1,this.wireframeLinewidth=1,this.setValues(e)}copy(e){return super.copy(e),this.depthPacking=e.depthPacking,this.map=e.map,this.alphaMap=e.alphaMap,this.displacementMap=e.displacementMap,this.displacementScale=e.displacementScale,this.displacementBias=e.displacementBias,this.wireframe=e.wireframe,this.wireframeLinewidth=e.wireframeLinewidth,this}}class _0 extends kn{constructor(e){super(),this.isMeshDistanceMaterial=!0,this.type="MeshDistanceMaterial",this.map=null,this.alphaMap=null,this.displacementMap=null,this.displacementScale=1,this.displacementBias=0,this.setValues(e)}copy(e){return super.copy(e),this.map=e.map,this.alphaMap=e.alphaMap,this.displacementMap=e.displacementMap,this.displacementScale=e.displacementScale,this.displacementBias=e.displacementBias,this}}function Co(i,e){return!i||i.constructor===e?i:typeof e.BYTES_PER_ELEMENT=="number"?new e(i):Array.prototype.slice.call(i)}function x0(i){return ArrayBuffer.isView(i)&&!(i instanceof DataView)}function M0(i){function e(r,s){return i[r]-i[s]}const t=i.length,n=new Array(t);for(let r=0;r!==t;++r)n[r]=r;return n.sort(e),n}function Od(i,e,t){const n=i.length,r=new i.constructor(n);for(let s=0,a=0;a!==n;++s){const o=t[s]*e;for(let c=0;c!==e;++c)r[a++]=i[o+c]}return r}function Fd(i,e,t,n){let r=1,s=i[0];for(;s!==void 0&&s[n]===void 0;)s=i[r++];if(s===void 0)return;let a=s[n];if(a!==void 0)if(Array.isArray(a))do a=s[n],a!==void 0&&(e.push(s.time),t.push(...a)),s=i[r++];while(s!==void 0);else if(a.toArray!==void 0)do a=s[n],a!==void 0&&(e.push(s.time),a.toArray(t,t.length)),s=i[r++];while(s!==void 0);else do a=s[n],a!==void 0&&(e.push(s.time),t.push(a)),s=i[r++];while(s!==void 0)}class ca{constructor(e,t,n,r){this.parameterPositions=e,this._cachedIndex=0,this.resultBuffer=r!==void 0?r:new t.constructor(n),this.sampleValues=t,this.valueSize=n,this.settings=null,this.DefaultSettings_={}}evaluate(e){const t=this.parameterPositions;let n=this._cachedIndex,r=t[n],s=t[n-1];n:{e:{let a;t:{i:if(!(e<r)){for(let o=n+2;;){if(r===void 0){if(e<s)break i;return n=t.length,this._cachedIndex=n,this.copySampleValue_(n-1)}if(n===o)break;if(s=r,r=t[++n],e<r)break e}a=t.length;break t}if(!(e>=s)){const o=t[1];e<o&&(n=2,s=o);for(let c=n-2;;){if(s===void 0)return this._cachedIndex=0,this.copySampleValue_(0);if(n===c)break;if(r=s,s=t[--n-1],e>=s)break e}a=n,n=0;break t}break n}for(;n<a;){const o=n+a>>>1;e<t[o]?a=o:n=o+1}if(r=t[n],s=t[n-1],s===void 0)return this._cachedIndex=0,this.copySampleValue_(0);if(r===void 0)return n=t.length,this._cachedIndex=n,this.copySampleValue_(n-1)}this._cachedIndex=n,this.intervalChanged_(n,s,r)}return this.interpolate_(n,s,e,r)}getSettings_(){return this.settings||this.DefaultSettings_}copySampleValue_(e){const t=this.resultBuffer,n=this.sampleValues,r=this.valueSize,s=e*r;for(let a=0;a!==r;++a)t[a]=n[s+a];return t}interpolate_(){throw new Error("call to abstract method")}intervalChanged_(){}}class S0 extends ca{constructor(e,t,n,r){super(e,t,n,r),this._weightPrev=-0,this._offsetPrev=-0,this._weightNext=-0,this._offsetNext=-0,this.DefaultSettings_={endingStart:Uh,endingEnd:Uh}}intervalChanged_(e,t,n){const r=this.parameterPositions;let s=e-2,a=e+1,o=r[s],c=r[a];if(o===void 0)switch(this.getSettings_().endingStart){case Oh:s=e,o=2*t-n;break;case Fh:s=r.length-2,o=t+r[s]-r[s+1];break;default:s=e,o=n}if(c===void 0)switch(this.getSettings_().endingEnd){case Oh:a=e,c=2*n-t;break;case Fh:a=1,c=n+r[1]-r[0];break;default:a=e-1,c=t}const l=(n-t)*.5,u=this.valueSize;this._weightPrev=l/(t-o),this._weightNext=l/(c-n),this._offsetPrev=s*u,this._offsetNext=a*u}interpolate_(e,t,n,r){const s=this.resultBuffer,a=this.sampleValues,o=this.valueSize,c=e*o,l=c-o,u=this._offsetPrev,f=this._offsetNext,h=this._weightPrev,d=this._weightNext,g=(n-t)/(r-t),v=g*g,m=v*g,p=-h*m+2*h*v-h*g,T=(1+h)*m+(-1.5-2*h)*v+(-.5+h)*g+1,S=(-1-d)*m+(1.5+d)*v+.5*g,x=d*m-d*v;for(let w=0;w!==o;++w)s[w]=p*a[u+w]+T*a[l+w]+S*a[c+w]+x*a[f+w];return s}}class E0 extends ca{constructor(e,t,n,r){super(e,t,n,r)}interpolate_(e,t,n,r){const s=this.resultBuffer,a=this.sampleValues,o=this.valueSize,c=e*o,l=c-o,u=(n-t)/(r-t),f=1-u;for(let h=0;h!==o;++h)s[h]=a[l+h]*f+a[c+h]*u;return s}}class y0 extends ca{constructor(e,t,n,r){super(e,t,n,r)}interpolate_(e){return this.copySampleValue_(e-1)}}class zn{constructor(e,t,n,r){if(e===void 0)throw new Error("THREE.KeyframeTrack: track name is undefined");if(t===void 0||t.length===0)throw new Error("THREE.KeyframeTrack: no keyframes in track named "+e);this.name=e,this.times=Co(t,this.TimeBufferType),this.values=Co(n,this.ValueBufferType),this.setInterpolation(r||this.DefaultInterpolation)}static toJSON(e){const t=e.constructor;let n;if(t.toJSON!==this.toJSON)n=t.toJSON(e);else{n={name:e.name,times:Co(e.times,Array),values:Co(e.values,Array)};const r=e.getInterpolation();r!==e.DefaultInterpolation&&(n.interpolation=r)}return n.type=e.ValueTypeName,n}InterpolantFactoryMethodDiscrete(e){return new y0(this.times,this.values,this.getValueSize(),e)}InterpolantFactoryMethodLinear(e){return new E0(this.times,this.values,this.getValueSize(),e)}InterpolantFactoryMethodSmooth(e){return new S0(this.times,this.values,this.getValueSize(),e)}setInterpolation(e){let t;switch(e){case Zs:t=this.InterpolantFactoryMethodDiscrete;break;case qs:t=this.InterpolantFactoryMethodLinear;break;case Tc:t=this.InterpolantFactoryMethodSmooth;break}if(t===void 0){const n="unsupported interpolation for "+this.ValueTypeName+" keyframe track named "+this.name;if(this.createInterpolant===void 0)if(e!==this.DefaultInterpolation)this.setInterpolation(this.DefaultInterpolation);else throw new Error(n);return console.warn("THREE.KeyframeTrack:",n),this}return this.createInterpolant=t,this}getInterpolation(){switch(this.createInterpolant){case this.InterpolantFactoryMethodDiscrete:return Zs;case this.InterpolantFactoryMethodLinear:return qs;case this.InterpolantFactoryMethodSmooth:return Tc}}getValueSize(){return this.values.length/this.times.length}shift(e){if(e!==0){const t=this.times;for(let n=0,r=t.length;n!==r;++n)t[n]+=e}return this}scale(e){if(e!==1){const t=this.times;for(let n=0,r=t.length;n!==r;++n)t[n]*=e}return this}trim(e,t){const n=this.times,r=n.length;let s=0,a=r-1;for(;s!==r&&n[s]<e;)++s;for(;a!==-1&&n[a]>t;)--a;if(++a,s!==0||a!==r){s>=a&&(a=Math.max(a,1),s=a-1);const o=this.getValueSize();this.times=n.slice(s,a),this.values=this.values.slice(s*o,a*o)}return this}validate(){let e=!0;const t=this.getValueSize();t-Math.floor(t)!==0&&(console.error("THREE.KeyframeTrack: Invalid value size in track.",this),e=!1);const n=this.times,r=this.values,s=n.length;s===0&&(console.error("THREE.KeyframeTrack: Track is empty.",this),e=!1);let a=null;for(let o=0;o!==s;o++){const c=n[o];if(typeof c=="number"&&isNaN(c)){console.error("THREE.KeyframeTrack: Time is not a valid number.",this,o,c),e=!1;break}if(a!==null&&a>c){console.error("THREE.KeyframeTrack: Out of order keys.",this,o,c,a),e=!1;break}a=c}if(r!==void 0&&x0(r))for(let o=0,c=r.length;o!==c;++o){const l=r[o];if(isNaN(l)){console.error("THREE.KeyframeTrack: Value is not a valid number.",this,o,l),e=!1;break}}return e}optimize(){const e=this.times.slice(),t=this.values.slice(),n=this.getValueSize(),r=this.getInterpolation()===Tc,s=e.length-1;let a=1;for(let o=1;o<s;++o){let c=!1;const l=e[o],u=e[o+1];if(l!==u&&(o!==1||l!==e[0]))if(r)c=!0;else{const f=o*n,h=f-n,d=f+n;for(let g=0;g!==n;++g){const v=t[f+g];if(v!==t[h+g]||v!==t[d+g]){c=!0;break}}}if(c){if(o!==a){e[a]=e[o];const f=o*n,h=a*n;for(let d=0;d!==n;++d)t[h+d]=t[f+d]}++a}}if(s>0){e[a]=e[s];for(let o=s*n,c=a*n,l=0;l!==n;++l)t[c+l]=t[o+l];++a}return a!==e.length?(this.times=e.slice(0,a),this.values=t.slice(0,a*n)):(this.times=e,this.values=t),this}clone(){const e=this.times.slice(),t=this.values.slice(),n=this.constructor,r=new n(this.name,e,t);return r.createInterpolant=this.createInterpolant,r}}zn.prototype.ValueTypeName="",zn.prototype.TimeBufferType=Float32Array,zn.prototype.ValueBufferType=Float32Array,zn.prototype.DefaultInterpolation=qs;class as extends zn{constructor(e,t,n){super(e,t,n)}}as.prototype.ValueTypeName="bool",as.prototype.ValueBufferType=Array,as.prototype.DefaultInterpolation=Zs,as.prototype.InterpolantFactoryMethodLinear=void 0,as.prototype.InterpolantFactoryMethodSmooth=void 0;class Bd extends zn{constructor(e,t,n,r){super(e,t,n,r)}}Bd.prototype.ValueTypeName="color";class os extends zn{constructor(e,t,n,r){super(e,t,n,r)}}os.prototype.ValueTypeName="number";class T0 extends ca{constructor(e,t,n,r){super(e,t,n,r)}interpolate_(e,t,n,r){const s=this.resultBuffer,a=this.sampleValues,o=this.valueSize,c=(n-t)/(r-t);let l=e*o;for(let u=l+o;l!==u;l+=4)Bi.slerpFlat(s,0,a,l-o,a,l,c);return s}}class ls extends zn{constructor(e,t,n,r){super(e,t,n,r)}InterpolantFactoryMethodLinear(e){return new T0(this.times,this.values,this.getValueSize(),e)}}ls.prototype.ValueTypeName="quaternion",ls.prototype.InterpolantFactoryMethodSmooth=void 0;class cs extends zn{constructor(e,t,n){super(e,t,n)}}cs.prototype.ValueTypeName="string",cs.prototype.ValueBufferType=Array,cs.prototype.DefaultInterpolation=Zs,cs.prototype.InterpolantFactoryMethodLinear=void 0,cs.prototype.InterpolantFactoryMethodSmooth=void 0;class us extends zn{constructor(e,t,n,r){super(e,t,n,r)}}us.prototype.ValueTypeName="vector";class A0{constructor(e="",t=-1,n=[],r=n_){this.name=e,this.tracks=n,this.duration=t,this.blendMode=r,this.uuid=Ln(),this.userData={},this.duration<0&&this.resetDuration()}static parse(e){const t=[],n=e.tracks,r=1/(e.fps||1);for(let a=0,o=n.length;a!==o;++a)t.push(w0(n[a]).scale(r));const s=new this(e.name,e.duration,t,e.blendMode);return s.uuid=e.uuid,s.userData=JSON.parse(e.userData||"{}"),s}static toJSON(e){const t=[],n=e.tracks,r={name:e.name,duration:e.duration,tracks:t,uuid:e.uuid,blendMode:e.blendMode,userData:JSON.stringify(e.userData)};for(let s=0,a=n.length;s!==a;++s)t.push(zn.toJSON(n[s]));return r}static CreateFromMorphTargetSequence(e,t,n,r){const s=t.length,a=[];for(let o=0;o<s;o++){let c=[],l=[];c.push((o+s-1)%s,o,(o+1)%s),l.push(0,1,0);const u=M0(c);c=Od(c,1,u),l=Od(l,1,u),!r&&c[0]===0&&(c.push(s),l.push(l[0])),a.push(new os(".morphTargetInfluences["+t[o].name+"]",c,l).scale(1/n))}return new this(e,-1,a)}static findByName(e,t){let n=e;if(!Array.isArray(e)){const r=e;n=r.geometry&&r.geometry.animations||r.animations}for(let r=0;r<n.length;r++)if(n[r].name===t)return n[r];return null}static CreateClipsFromMorphTargetSequences(e,t,n){const r={},s=/^([\w-]*?)([\d]+)$/;for(let o=0,c=e.length;o<c;o++){const l=e[o],u=l.name.match(s);if(u&&u.length>1){const f=u[1];let h=r[f];h||(r[f]=h=[]),h.push(l)}}const a=[];for(const o in r)a.push(this.CreateFromMorphTargetSequence(o,r[o],t,n));return a}static parseAnimation(e,t){if(console.warn("THREE.AnimationClip: parseAnimation() is deprecated and will be removed with r185"),!e)return console.error("THREE.AnimationClip: No animation in JSONLoader data."),null;const n=function(f,h,d,g,v){if(d.length!==0){const m=[],p=[];Fd(d,m,p,g),m.length!==0&&v.push(new f(h,m,p))}},r=[],s=e.name||"default",a=e.fps||30,o=e.blendMode;let c=e.length||-1;const l=e.hierarchy||[];for(let f=0;f<l.length;f++){const h=l[f].keys;if(!(!h||h.length===0))if(h[0].morphTargets){const d={};let g;for(g=0;g<h.length;g++)if(h[g].morphTargets)for(let v=0;v<h[g].morphTargets.length;v++)d[h[g].morphTargets[v]]=-1;for(const v in d){const m=[],p=[];for(let T=0;T!==h[g].morphTargets.length;++T){const S=h[g];m.push(S.time),p.push(S.morphTarget===v?1:0)}r.push(new os(".morphTargetInfluence["+v+"]",m,p))}c=d.length*a}else{const d=".bones["+t[f].name+"]";n(us,d+".position",h,"pos",r),n(ls,d+".quaternion",h,"rot",r),n(us,d+".scale",h,"scl",r)}}return r.length===0?null:new this(s,c,r,o)}resetDuration(){const e=this.tracks;let t=0;for(let n=0,r=e.length;n!==r;++n){const s=this.tracks[n];t=Math.max(t,s.times[s.times.length-1])}return this.duration=t,this}trim(){for(let e=0;e<this.tracks.length;e++)this.tracks[e].trim(0,this.duration);return this}validate(){let e=!0;for(let t=0;t<this.tracks.length;t++)e=e&&this.tracks[t].validate();return e}optimize(){for(let e=0;e<this.tracks.length;e++)this.tracks[e].optimize();return this}clone(){const e=[];for(let n=0;n<this.tracks.length;n++)e.push(this.tracks[n].clone());const t=new this.constructor(this.name,this.duration,e,this.blendMode);return t.userData=JSON.parse(JSON.stringify(this.userData)),t}toJSON(){return this.constructor.toJSON(this)}}function b0(i){switch(i.toLowerCase()){case"scalar":case"double":case"float":case"number":case"integer":return os;case"vector":case"vector2":case"vector3":case"vector4":return us;case"color":return Bd;case"quaternion":return ls;case"bool":case"boolean":return as;case"string":return cs}throw new Error("THREE.KeyframeTrack: Unsupported typeName: "+i)}function w0(i){if(i.type===void 0)throw new Error("THREE.KeyframeTrack: track type undefined, can not parse");const e=b0(i.type);if(i.times===void 0){const t=[],n=[];Fd(i.keys,t,n,"value"),i.times=t,i.values=n}return e.parse!==void 0?e.parse(i):new e(i.name,i.times,i.values,i.interpolation)}const Ti={enabled:!1,files:{},add:function(i,e){this.enabled!==!1&&(this.files[i]=e)},get:function(i){if(this.enabled!==!1)return this.files[i]},remove:function(i){delete this.files[i]},clear:function(){this.files={}}};class R0{constructor(e,t,n){const r=this;let s=!1,a=0,o=0,c;const l=[];this.onStart=void 0,this.onLoad=e,this.onProgress=t,this.onError=n,this.abortController=new AbortController,this.itemStart=function(u){o++,s===!1&&r.onStart!==void 0&&r.onStart(u,a,o),s=!0},this.itemEnd=function(u){a++,r.onProgress!==void 0&&r.onProgress(u,a,o),a===o&&(s=!1,r.onLoad!==void 0&&r.onLoad())},this.itemError=function(u){r.onError!==void 0&&r.onError(u)},this.resolveURL=function(u){return c?c(u):u},this.setURLModifier=function(u){return c=u,this},this.addHandler=function(u,f){return l.push(u,f),this},this.removeHandler=function(u){const f=l.indexOf(u);return f!==-1&&l.splice(f,2),this},this.getHandler=function(u){for(let f=0,h=l.length;f<h;f+=2){const d=l[f],g=l[f+1];if(d.global&&(d.lastIndex=0),d.test(u))return g}return null},this.abort=function(){return this.abortController.abort(),this.abortController=new AbortController,this}}}const C0=new R0;class fs{constructor(e){this.manager=e!==void 0?e:C0,this.crossOrigin="anonymous",this.withCredentials=!1,this.path="",this.resourcePath="",this.requestHeader={}}load(){}loadAsync(e,t){const n=this;return new Promise(function(r,s){n.load(e,r,t,s)})}parse(){}setCrossOrigin(e){return this.crossOrigin=e,this}setWithCredentials(e){return this.withCredentials=e,this}setPath(e){return this.path=e,this}setResourcePath(e){return this.resourcePath=e,this}setRequestHeader(e){return this.requestHeader=e,this}abort(){return this}}fs.DEFAULT_MATERIAL_NAME="__DEFAULT";const Ai={};class I0 extends Error{constructor(e,t){super(e),this.response=t}}class kd extends fs{constructor(e){super(e),this.mimeType="",this.responseType="",this._abortController=new AbortController}load(e,t,n,r){e===void 0&&(e=""),this.path!==void 0&&(e=this.path+e),e=this.manager.resolveURL(e);const s=Ti.get(`file:${e}`);if(s!==void 0)return this.manager.itemStart(e),setTimeout(()=>{t&&t(s),this.manager.itemEnd(e)},0),s;if(Ai[e]!==void 0){Ai[e].push({onLoad:t,onProgress:n,onError:r});return}Ai[e]=[],Ai[e].push({onLoad:t,onProgress:n,onError:r});const a=new Request(e,{headers:new Headers(this.requestHeader),credentials:this.withCredentials?"include":"same-origin",signal:typeof AbortSignal.any=="function"?AbortSignal.any([this._abortController.signal,this.manager.abortController.signal]):this._abortController.signal}),o=this.mimeType,c=this.responseType;fetch(a).then(l=>{if(l.status===200||l.status===0){if(l.status===0&&console.warn("THREE.FileLoader: HTTP Status 0 received."),typeof ReadableStream>"u"||l.body===void 0||l.body.getReader===void 0)return l;const u=Ai[e],f=l.body.getReader(),h=l.headers.get("X-File-Size")||l.headers.get("Content-Length"),d=h?parseInt(h):0,g=d!==0;let v=0;const m=new ReadableStream({start(p){T();function T(){f.read().then(({done:S,value:x})=>{if(S)p.close();else{v+=x.byteLength;const w=new ProgressEvent("progress",{lengthComputable:g,loaded:v,total:d});for(let A=0,R=u.length;A<R;A++){const L=u[A];L.onProgress&&L.onProgress(w)}p.enqueue(x),T()}},S=>{p.error(S)})}}});return new Response(m)}else throw new I0(`fetch for "${l.url}" responded with ${l.status}: ${l.statusText}`,l)}).then(l=>{switch(c){case"arraybuffer":return l.arrayBuffer();case"blob":return l.blob();case"document":return l.text().then(u=>new DOMParser().parseFromString(u,o));case"json":return l.json();default:if(o==="")return l.text();{const f=/charset="?([^;"\s]*)"?/i.exec(o),h=f&&f[1]?f[1].toLowerCase():void 0,d=new TextDecoder(h);return l.arrayBuffer().then(g=>d.decode(g))}}}).then(l=>{Ti.add(`file:${e}`,l);const u=Ai[e];delete Ai[e];for(let f=0,h=u.length;f<h;f++){const d=u[f];d.onLoad&&d.onLoad(l)}}).catch(l=>{const u=Ai[e];if(u===void 0)throw this.manager.itemError(e),l;delete Ai[e];for(let f=0,h=u.length;f<h;f++){const d=u[f];d.onError&&d.onError(l)}this.manager.itemError(e)}).finally(()=>{this.manager.itemEnd(e)}),this.manager.itemStart(e)}setResponseType(e){return this.responseType=e,this}setMimeType(e){return this.mimeType=e,this}abort(){return this._abortController.abort(),this._abortController=new AbortController,this}}const hs=new WeakMap;class P0 extends fs{constructor(e){super(e)}load(e,t,n,r){this.path!==void 0&&(e=this.path+e),e=this.manager.resolveURL(e);const s=this,a=Ti.get(`image:${e}`);if(a!==void 0){if(a.complete===!0)s.manager.itemStart(e),setTimeout(function(){t&&t(a),s.manager.itemEnd(e)},0);else{let f=hs.get(a);f===void 0&&(f=[],hs.set(a,f)),f.push({onLoad:t,onError:r})}return a}const o=Qs("img");function c(){u(),t&&t(this);const f=hs.get(this)||[];for(let h=0;h<f.length;h++){const d=f[h];d.onLoad&&d.onLoad(this)}hs.delete(this),s.manager.itemEnd(e)}function l(f){u(),r&&r(f),Ti.remove(`image:${e}`);const h=hs.get(this)||[];for(let d=0;d<h.length;d++){const g=h[d];g.onError&&g.onError(f)}hs.delete(this),s.manager.itemError(e),s.manager.itemEnd(e)}function u(){o.removeEventListener("load",c,!1),o.removeEventListener("error",l,!1)}return o.addEventListener("load",c,!1),o.addEventListener("error",l,!1),e.slice(0,5)!=="data:"&&this.crossOrigin!==void 0&&(o.crossOrigin=this.crossOrigin),Ti.add(`image:${e}`,o),s.manager.itemStart(e),o.src=e,o}}class D0 extends fs{constructor(e){super(e)}load(e,t,n,r){const s=new It,a=new P0(this.manager);return a.setCrossOrigin(this.crossOrigin),a.setPath(this.path),a.load(e,function(o){s.image=o,s.needsUpdate=!0,t!==void 0&&t(s)},n,r),s}}class Io extends ht{constructor(e,t=1){super(),this.isLight=!0,this.type="Light",this.color=new Pe(e),this.intensity=t}dispose(){}copy(e,t){return super.copy(e,t),this.color.copy(e.color),this.intensity=e.intensity,this}toJSON(e){const t=super.toJSON(e);return t.object.color=this.color.getHex(),t.object.intensity=this.intensity,this.groundColor!==void 0&&(t.object.groundColor=this.groundColor.getHex()),this.distance!==void 0&&(t.object.distance=this.distance),this.angle!==void 0&&(t.object.angle=this.angle),this.decay!==void 0&&(t.object.decay=this.decay),this.penumbra!==void 0&&(t.object.penumbra=this.penumbra),this.shadow!==void 0&&(t.object.shadow=this.shadow.toJSON()),this.target!==void 0&&(t.object.target=this.target.uuid),t}}class L0 extends Io{constructor(e,t,n){super(e,n),this.isHemisphereLight=!0,this.type="HemisphereLight",this.position.copy(ht.DEFAULT_UP),this.updateMatrix(),this.groundColor=new Pe(t)}copy(e,t){return super.copy(e,t),this.groundColor.copy(e.groundColor),this}}const au=new Be,zd=new N,Hd=new N;class ou{constructor(e){this.camera=e,this.intensity=1,this.bias=0,this.normalBias=0,this.radius=1,this.blurSamples=8,this.mapSize=new Xe(512,512),this.mapType=qn,this.map=null,this.mapPass=null,this.matrix=new Be,this.autoUpdate=!0,this.needsUpdate=!1,this._frustum=new nu,this._frameExtents=new Xe(1,1),this._viewportCount=1,this._viewports=[new Qe(0,0,1,1)]}getViewportCount(){return this._viewportCount}getFrustum(){return this._frustum}updateMatrices(e){const t=this.camera,n=this.matrix;zd.setFromMatrixPosition(e.matrixWorld),t.position.copy(zd),Hd.setFromMatrixPosition(e.target.matrixWorld),t.lookAt(Hd),t.updateMatrixWorld(),au.multiplyMatrices(t.projectionMatrix,t.matrixWorldInverse),this._frustum.setFromProjectionMatrix(au,t.coordinateSystem,t.reversedDepth),t.reversedDepth?n.set(.5,0,0,.5,0,.5,0,.5,0,0,1,0,0,0,0,1):n.set(.5,0,0,.5,0,.5,0,.5,0,0,.5,.5,0,0,0,1),n.multiply(au)}getViewport(e){return this._viewports[e]}getFrameExtents(){return this._frameExtents}dispose(){this.map&&this.map.dispose(),this.mapPass&&this.mapPass.dispose()}copy(e){return this.camera=e.camera.clone(),this.intensity=e.intensity,this.bias=e.bias,this.radius=e.radius,this.autoUpdate=e.autoUpdate,this.needsUpdate=e.needsUpdate,this.normalBias=e.normalBias,this.blurSamples=e.blurSamples,this.mapSize.copy(e.mapSize),this}clone(){return new this.constructor().copy(this)}toJSON(){const e={};return this.intensity!==1&&(e.intensity=this.intensity),this.bias!==0&&(e.bias=this.bias),this.normalBias!==0&&(e.normalBias=this.normalBias),this.radius!==1&&(e.radius=this.radius),(this.mapSize.x!==512||this.mapSize.y!==512)&&(e.mapSize=this.mapSize.toArray()),e.camera=this.camera.toJSON(!1).object,delete e.camera.matrix,e}}class N0 extends ou{constructor(){super(new an(50,1,.5,500)),this.isSpotLightShadow=!0,this.focus=1,this.aspect=1}updateMatrices(e){const t=this.camera,n=Wr*2*e.angle*this.focus,r=this.mapSize.width/this.mapSize.height*this.aspect,s=e.distance||t.far;(n!==t.fov||r!==t.aspect||s!==t.far)&&(t.fov=n,t.aspect=r,t.far=s,t.updateProjectionMatrix()),super.updateMatrices(e)}copy(e){return super.copy(e),this.focus=e.focus,this}}class U0 extends Io{constructor(e,t,n=0,r=Math.PI/3,s=0,a=2){super(e,t),this.isSpotLight=!0,this.type="SpotLight",this.position.copy(ht.DEFAULT_UP),this.updateMatrix(),this.target=new ht,this.distance=n,this.angle=r,this.penumbra=s,this.decay=a,this.map=null,this.shadow=new N0}get power(){return this.intensity*Math.PI}set power(e){this.intensity=e/Math.PI}dispose(){this.shadow.dispose()}copy(e,t){return super.copy(e,t),this.distance=e.distance,this.angle=e.angle,this.penumbra=e.penumbra,this.decay=e.decay,this.target=e.target.clone(),this.shadow=e.shadow.clone(),this}}const Gd=new Be,ua=new N,lu=new N;class O0 extends ou{constructor(){super(new an(90,1,.5,500)),this.isPointLightShadow=!0,this._frameExtents=new Xe(4,2),this._viewportCount=6,this._viewports=[new Qe(2,1,1,1),new Qe(0,1,1,1),new Qe(3,1,1,1),new Qe(1,1,1,1),new Qe(3,0,1,1),new Qe(1,0,1,1)],this._cubeDirections=[new N(1,0,0),new N(-1,0,0),new N(0,0,1),new N(0,0,-1),new N(0,1,0),new N(0,-1,0)],this._cubeUps=[new N(0,1,0),new N(0,1,0),new N(0,1,0),new N(0,1,0),new N(0,0,1),new N(0,0,-1)]}updateMatrices(e,t=0){const n=this.camera,r=this.matrix,s=e.distance||n.far;s!==n.far&&(n.far=s,n.updateProjectionMatrix()),ua.setFromMatrixPosition(e.matrixWorld),n.position.copy(ua),lu.copy(n.position),lu.add(this._cubeDirections[t]),n.up.copy(this._cubeUps[t]),n.lookAt(lu),n.updateMatrixWorld(),r.makeTranslation(-ua.x,-ua.y,-ua.z),Gd.multiplyMatrices(n.projectionMatrix,n.matrixWorldInverse),this._frustum.setFromProjectionMatrix(Gd,n.coordinateSystem,n.reversedDepth)}}class F0 extends Io{constructor(e,t,n=0,r=2){super(e,t),this.isPointLight=!0,this.type="PointLight",this.distance=n,this.decay=r,this.shadow=new O0}get power(){return this.intensity*4*Math.PI}set power(e){this.intensity=e/(4*Math.PI)}dispose(){this.shadow.dispose()}copy(e,t){return super.copy(e,t),this.distance=e.distance,this.decay=e.decay,this.shadow=e.shadow.clone(),this}}class Po extends hd{constructor(e=-1,t=1,n=1,r=-1,s=.1,a=2e3){super(),this.isOrthographicCamera=!0,this.type="OrthographicCamera",this.zoom=1,this.view=null,this.left=e,this.right=t,this.top=n,this.bottom=r,this.near=s,this.far=a,this.updateProjectionMatrix()}copy(e,t){return super.copy(e,t),this.left=e.left,this.right=e.right,this.top=e.top,this.bottom=e.bottom,this.near=e.near,this.far=e.far,this.zoom=e.zoom,this.view=e.view===null?null:Object.assign({},e.view),this}setViewOffset(e,t,n,r,s,a){this.view===null&&(this.view={enabled:!0,fullWidth:1,fullHeight:1,offsetX:0,offsetY:0,width:1,height:1}),this.view.enabled=!0,this.view.fullWidth=e,this.view.fullHeight=t,this.view.offsetX=n,this.view.offsetY=r,this.view.width=s,this.view.height=a,this.updateProjectionMatrix()}clearViewOffset(){this.view!==null&&(this.view.enabled=!1),this.updateProjectionMatrix()}updateProjectionMatrix(){const e=(this.right-this.left)/(2*this.zoom),t=(this.top-this.bottom)/(2*this.zoom),n=(this.right+this.left)/2,r=(this.top+this.bottom)/2;let s=n-e,a=n+e,o=r+t,c=r-t;if(this.view!==null&&this.view.enabled){const l=(this.right-this.left)/this.view.fullWidth/this.zoom,u=(this.top-this.bottom)/this.view.fullHeight/this.zoom;s+=l*this.view.offsetX,a=s+l*this.view.width,o-=u*this.view.offsetY,c=o-u*this.view.height}this.projectionMatrix.makeOrthographic(s,a,o,c,this.near,this.far,this.coordinateSystem,this.reversedDepth),this.projectionMatrixInverse.copy(this.projectionMatrix).invert()}toJSON(e){const t=super.toJSON(e);return t.object.zoom=this.zoom,t.object.left=this.left,t.object.right=this.right,t.object.top=this.top,t.object.bottom=this.bottom,t.object.near=this.near,t.object.far=this.far,this.view!==null&&(t.object.view=Object.assign({},this.view)),t}}class B0 extends ou{constructor(){super(new Po(-5,5,5,-5,.5,500)),this.isDirectionalLightShadow=!0}}class Vd extends Io{constructor(e,t){super(e,t),this.isDirectionalLight=!0,this.type="DirectionalLight",this.position.copy(ht.DEFAULT_UP),this.updateMatrix(),this.target=new ht,this.shadow=new B0}dispose(){this.shadow.dispose()}copy(e){return super.copy(e),this.target=e.target.clone(),this.shadow=e.shadow.clone(),this}}class fa{static extractUrlBase(e){const t=e.lastIndexOf("/");return t===-1?"./":e.slice(0,t+1)}static resolveURL(e,t){return typeof e!="string"||e===""?"":(/^https?:\/\//i.test(t)&&/^\//.test(e)&&(t=t.replace(/(^https?:\/\/[^\/]+).*/i,"$1")),/^(https?:)?\/\//i.test(e)||/^data:.*,.*$/i.test(e)||/^blob:.*$/i.test(e)?e:t+e)}}const cu=new WeakMap;class k0 extends fs{constructor(e){super(e),this.isImageBitmapLoader=!0,typeof createImageBitmap>"u"&&console.warn("THREE.ImageBitmapLoader: createImageBitmap() not supported."),typeof fetch>"u"&&console.warn("THREE.ImageBitmapLoader: fetch() not supported."),this.options={premultiplyAlpha:"none"},this._abortController=new AbortController}setOptions(e){return this.options=e,this}load(e,t,n,r){e===void 0&&(e=""),this.path!==void 0&&(e=this.path+e),e=this.manager.resolveURL(e);const s=this,a=Ti.get(`image-bitmap:${e}`);if(a!==void 0){if(s.manager.itemStart(e),a.then){a.then(l=>{if(cu.has(a)===!0)r&&r(cu.get(a)),s.manager.itemError(e),s.manager.itemEnd(e);else return t&&t(l),s.manager.itemEnd(e),l});return}return setTimeout(function(){t&&t(a),s.manager.itemEnd(e)},0),a}const o={};o.credentials=this.crossOrigin==="anonymous"?"same-origin":"include",o.headers=this.requestHeader,o.signal=typeof AbortSignal.any=="function"?AbortSignal.any([this._abortController.signal,this.manager.abortController.signal]):this._abortController.signal;const c=fetch(e,o).then(function(l){return l.blob()}).then(function(l){return createImageBitmap(l,Object.assign(s.options,{colorSpaceConversion:"none"}))}).then(function(l){return Ti.add(`image-bitmap:${e}`,l),t&&t(l),s.manager.itemEnd(e),l}).catch(function(l){r&&r(l),cu.set(c,l),Ti.remove(`image-bitmap:${e}`),s.manager.itemError(e),s.manager.itemEnd(e)});Ti.add(`image-bitmap:${e}`,c),s.manager.itemStart(e)}abort(){return this._abortController.abort(),this._abortController=new AbortController,this}}class z0 extends an{constructor(e=[]){super(),this.isArrayCamera=!0,this.isMultiViewCamera=!1,this.cameras=e}}const uu="\\[\\]\\.:\\/",H0=new RegExp("["+uu+"]","g"),fu="[^"+uu+"]",G0="[^"+uu.replace("\\.","")+"]",V0=/((?:WC+[\/:])*)/.source.replace("WC",fu),W0=/(WCOD+)?/.source.replace("WCOD",G0),X0=/(?:\.(WC+)(?:\[(.+)\])?)?/.source.replace("WC",fu),Y0=/\.(WC+)(?:\[(.+)\])?/.source.replace("WC",fu),j0=new RegExp("^"+V0+W0+X0+Y0+"$"),Z0=["material","materials","bones","map"];class q0{constructor(e,t,n){const r=n||tt.parseTrackName(t);this._targetGroup=e,this._bindings=e.subscribe_(t,r)}getValue(e,t){this.bind();const n=this._targetGroup.nCachedObjects_,r=this._bindings[n];r!==void 0&&r.getValue(e,t)}setValue(e,t){const n=this._bindings;for(let r=this._targetGroup.nCachedObjects_,s=n.length;r!==s;++r)n[r].setValue(e,t)}bind(){const e=this._bindings;for(let t=this._targetGroup.nCachedObjects_,n=e.length;t!==n;++t)e[t].bind()}unbind(){const e=this._bindings;for(let t=this._targetGroup.nCachedObjects_,n=e.length;t!==n;++t)e[t].unbind()}}class tt{constructor(e,t,n){this.path=t,this.parsedPath=n||tt.parseTrackName(t),this.node=tt.findNode(e,this.parsedPath.nodeName),this.rootNode=e,this.getValue=this._getValue_unbound,this.setValue=this._setValue_unbound}static create(e,t,n){return e&&e.isAnimationObjectGroup?new tt.Composite(e,t,n):new tt(e,t,n)}static sanitizeNodeName(e){return e.replace(/\s/g,"_").replace(H0,"")}static parseTrackName(e){const t=j0.exec(e);if(t===null)throw new Error("PropertyBinding: Cannot parse trackName: "+e);const n={nodeName:t[2],objectName:t[3],objectIndex:t[4],propertyName:t[5],propertyIndex:t[6]},r=n.nodeName&&n.nodeName.lastIndexOf(".");if(r!==void 0&&r!==-1){const s=n.nodeName.substring(r+1);Z0.indexOf(s)!==-1&&(n.nodeName=n.nodeName.substring(0,r),n.objectName=s)}if(n.propertyName===null||n.propertyName.length===0)throw new Error("PropertyBinding: can not parse propertyName from trackName: "+e);return n}static findNode(e,t){if(t===void 0||t===""||t==="."||t===-1||t===e.name||t===e.uuid)return e;if(e.skeleton){const n=e.skeleton.getBoneByName(t);if(n!==void 0)return n}if(e.children){const n=function(s){for(let a=0;a<s.length;a++){const o=s[a];if(o.name===t||o.uuid===t)return o;const c=n(o.children);if(c)return c}return null},r=n(e.children);if(r)return r}return null}_getValue_unavailable(){}_setValue_unavailable(){}_getValue_direct(e,t){e[t]=this.targetObject[this.propertyName]}_getValue_array(e,t){const n=this.resolvedProperty;for(let r=0,s=n.length;r!==s;++r)e[t++]=n[r]}_getValue_arrayElement(e,t){e[t]=this.resolvedProperty[this.propertyIndex]}_getValue_toArray(e,t){this.resolvedProperty.toArray(e,t)}_setValue_direct(e,t){this.targetObject[this.propertyName]=e[t]}_setValue_direct_setNeedsUpdate(e,t){this.targetObject[this.propertyName]=e[t],this.targetObject.needsUpdate=!0}_setValue_direct_setMatrixWorldNeedsUpdate(e,t){this.targetObject[this.propertyName]=e[t],this.targetObject.matrixWorldNeedsUpdate=!0}_setValue_array(e,t){const n=this.resolvedProperty;for(let r=0,s=n.length;r!==s;++r)n[r]=e[t++]}_setValue_array_setNeedsUpdate(e,t){const n=this.resolvedProperty;for(let r=0,s=n.length;r!==s;++r)n[r]=e[t++];this.targetObject.needsUpdate=!0}_setValue_array_setMatrixWorldNeedsUpdate(e,t){const n=this.resolvedProperty;for(let r=0,s=n.length;r!==s;++r)n[r]=e[t++];this.targetObject.matrixWorldNeedsUpdate=!0}_setValue_arrayElement(e,t){this.resolvedProperty[this.propertyIndex]=e[t]}_setValue_arrayElement_setNeedsUpdate(e,t){this.resolvedProperty[this.propertyIndex]=e[t],this.targetObject.needsUpdate=!0}_setValue_arrayElement_setMatrixWorldNeedsUpdate(e,t){this.resolvedProperty[this.propertyIndex]=e[t],this.targetObject.matrixWorldNeedsUpdate=!0}_setValue_fromArray(e,t){this.resolvedProperty.fromArray(e,t)}_setValue_fromArray_setNeedsUpdate(e,t){this.resolvedProperty.fromArray(e,t),this.targetObject.needsUpdate=!0}_setValue_fromArray_setMatrixWorldNeedsUpdate(e,t){this.resolvedProperty.fromArray(e,t),this.targetObject.matrixWorldNeedsUpdate=!0}_getValue_unbound(e,t){this.bind(),this.getValue(e,t)}_setValue_unbound(e,t){this.bind(),this.setValue(e,t)}bind(){let e=this.node;const t=this.parsedPath,n=t.objectName,r=t.propertyName;let s=t.propertyIndex;if(e||(e=tt.findNode(this.rootNode,t.nodeName),this.node=e),this.getValue=this._getValue_unavailable,this.setValue=this._setValue_unavailable,!e){console.warn("THREE.PropertyBinding: No target node found for track: "+this.path+".");return}if(n){let l=t.objectIndex;switch(n){case"materials":if(!e.material){console.error("THREE.PropertyBinding: Can not bind to material as node does not have a material.",this);return}if(!e.material.materials){console.error("THREE.PropertyBinding: Can not bind to material.materials as node.material does not have a materials array.",this);return}e=e.material.materials;break;case"bones":if(!e.skeleton){console.error("THREE.PropertyBinding: Can not bind to bones as node does not have a skeleton.",this);return}e=e.skeleton.bones;for(let u=0;u<e.length;u++)if(e[u].name===l){l=u;break}break;case"map":if("map"in e){e=e.map;break}if(!e.material){console.error("THREE.PropertyBinding: Can not bind to material as node does not have a material.",this);return}if(!e.material.map){console.error("THREE.PropertyBinding: Can not bind to material.map as node.material does not have a map.",this);return}e=e.material.map;break;default:if(e[n]===void 0){console.error("THREE.PropertyBinding: Can not bind to objectName of node undefined.",this);return}e=e[n]}if(l!==void 0){if(e[l]===void 0){console.error("THREE.PropertyBinding: Trying to bind to objectIndex of objectName, but is undefined.",this,e);return}e=e[l]}}const a=e[r];if(a===void 0){const l=t.nodeName;console.error("THREE.PropertyBinding: Trying to update property for track: "+l+"."+r+" but it wasn't found.",e);return}let o=this.Versioning.None;this.targetObject=e,e.isMaterial===!0?o=this.Versioning.NeedsUpdate:e.isObject3D===!0&&(o=this.Versioning.MatrixWorldNeedsUpdate);let c=this.BindingType.Direct;if(s!==void 0){if(r==="morphTargetInfluences"){if(!e.geometry){console.error("THREE.PropertyBinding: Can not bind to morphTargetInfluences because node does not have a geometry.",this);return}if(!e.geometry.morphAttributes){console.error("THREE.PropertyBinding: Can not bind to morphTargetInfluences because node does not have a geometry.morphAttributes.",this);return}e.morphTargetDictionary[s]!==void 0&&(s=e.morphTargetDictionary[s])}c=this.BindingType.ArrayElement,this.resolvedProperty=a,this.propertyIndex=s}else a.fromArray!==void 0&&a.toArray!==void 0?(c=this.BindingType.HasFromToArray,this.resolvedProperty=a):Array.isArray(a)?(c=this.BindingType.EntireArray,this.resolvedProperty=a):this.propertyName=r;this.getValue=this.GetterByBindingType[c],this.setValue=this.SetterByBindingTypeAndVersioning[c][o]}unbind(){this.node=null,this.getValue=this._getValue_unbound,this.setValue=this._setValue_unbound}}tt.Composite=q0,tt.prototype.BindingType={Direct:0,EntireArray:1,ArrayElement:2,HasFromToArray:3},tt.prototype.Versioning={None:0,NeedsUpdate:1,MatrixWorldNeedsUpdate:2},tt.prototype.GetterByBindingType=[tt.prototype._getValue_direct,tt.prototype._getValue_array,tt.prototype._getValue_arrayElement,tt.prototype._getValue_toArray],tt.prototype.SetterByBindingTypeAndVersioning=[[tt.prototype._setValue_direct,tt.prototype._setValue_direct_setNeedsUpdate,tt.prototype._setValue_direct_setMatrixWorldNeedsUpdate],[tt.prototype._setValue_array,tt.prototype._setValue_array_setNeedsUpdate,tt.prototype._setValue_array_setMatrixWorldNeedsUpdate],[tt.prototype._setValue_arrayElement,tt.prototype._setValue_arrayElement_setNeedsUpdate,tt.prototype._setValue_arrayElement_setMatrixWorldNeedsUpdate],[tt.prototype._setValue_fromArray,tt.prototype._setValue_fromArray_setNeedsUpdate,tt.prototype._setValue_fromArray_setMatrixWorldNeedsUpdate]];function Wd(i,e,t,n){const r=J0(n);switch(t){case Dh:return i*e;case Yl:return i*e/r.components*r.byteLength;case jl:return i*e/r.components*r.byteLength;case Nh:return i*e*2/r.components*r.byteLength;case Zl:return i*e*2/r.components*r.byteLength;case Lh:return i*e*3/r.components*r.byteLength;case En:return i*e*4/r.components*r.byteLength;case ql:return i*e*4/r.components*r.byteLength;case qa:case Ja:return Math.floor((i+3)/4)*Math.floor((e+3)/4)*8;case Ka:case Qa:return Math.floor((i+3)/4)*Math.floor((e+3)/4)*16;case Kl:case $l:return Math.max(i,16)*Math.max(e,8)/4;case Jl:case Ql:return Math.max(i,8)*Math.max(e,8)/2;case ec:case tc:return Math.floor((i+3)/4)*Math.floor((e+3)/4)*8;case nc:return Math.floor((i+3)/4)*Math.floor((e+3)/4)*16;case ic:return Math.floor((i+3)/4)*Math.floor((e+3)/4)*16;case rc:return Math.floor((i+4)/5)*Math.floor((e+3)/4)*16;case sc:return Math.floor((i+4)/5)*Math.floor((e+4)/5)*16;case ac:return Math.floor((i+5)/6)*Math.floor((e+4)/5)*16;case oc:return Math.floor((i+5)/6)*Math.floor((e+5)/6)*16;case lc:return Math.floor((i+7)/8)*Math.floor((e+4)/5)*16;case cc:return Math.floor((i+7)/8)*Math.floor((e+5)/6)*16;case uc:return Math.floor((i+7)/8)*Math.floor((e+7)/8)*16;case fc:return Math.floor((i+9)/10)*Math.floor((e+4)/5)*16;case hc:return Math.floor((i+9)/10)*Math.floor((e+5)/6)*16;case dc:return Math.floor((i+9)/10)*Math.floor((e+7)/8)*16;case pc:return Math.floor((i+9)/10)*Math.floor((e+9)/10)*16;case mc:return Math.floor((i+11)/12)*Math.floor((e+9)/10)*16;case gc:return Math.floor((i+11)/12)*Math.floor((e+11)/12)*16;case vc:case _c:case xc:return Math.ceil(i/4)*Math.ceil(e/4)*16;case Mc:case Sc:return Math.ceil(i/4)*Math.ceil(e/4)*8;case Ec:case yc:return Math.ceil(i/4)*Math.ceil(e/4)*16}throw new Error(`Unable to determine texture byte length for ${t} format.`)}function J0(i){switch(i){case qn:case Rh:return{byteLength:1,components:1};case Vs:case Ch:case Ws:return{byteLength:2,components:1};case Wl:case Xl:return{byteLength:2,components:4};case lr:case Vl:case Dn:return{byteLength:4,components:1};case Ih:case Ph:return{byteLength:4,components:3}}throw new Error(`Unknown texture type ${i}.`)}typeof __THREE_DEVTOOLS__<"u"&&__THREE_DEVTOOLS__.dispatchEvent(new CustomEvent("register",{detail:{revision:Pl}})),typeof window<"u"&&(window.__THREE__?console.warn("WARNING: Multiple instances of Three.js being imported."):window.__THREE__=Pl);function Xd(){let i=null,e=!1,t=null,n=null;function r(s,a){t(s,a),n=i.requestAnimationFrame(r)}return{start:function(){e!==!0&&t!==null&&(n=i.requestAnimationFrame(r),e=!0)},stop:function(){i.cancelAnimationFrame(n),e=!1},setAnimationLoop:function(s){t=s},setContext:function(s){i=s}}}function K0(i){const e=new WeakMap;function t(o,c){const l=o.array,u=o.usage,f=l.byteLength,h=i.createBuffer();i.bindBuffer(c,h),i.bufferData(c,l,u),o.onUploadCallback();let d;if(l instanceof Float32Array)d=i.FLOAT;else if(typeof Float16Array<"u"&&l instanceof Float16Array)d=i.HALF_FLOAT;else if(l instanceof Uint16Array)o.isFloat16BufferAttribute?d=i.HALF_FLOAT:d=i.UNSIGNED_SHORT;else if(l instanceof Int16Array)d=i.SHORT;else if(l instanceof Uint32Array)d=i.UNSIGNED_INT;else if(l instanceof Int32Array)d=i.INT;else if(l instanceof Int8Array)d=i.BYTE;else if(l instanceof Uint8Array)d=i.UNSIGNED_BYTE;else if(l instanceof Uint8ClampedArray)d=i.UNSIGNED_BYTE;else throw new Error("THREE.WebGLAttributes: Unsupported buffer data format: "+l);return{buffer:h,type:d,bytesPerElement:l.BYTES_PER_ELEMENT,version:o.version,size:f}}function n(o,c,l){const u=c.array,f=c.updateRanges;if(i.bindBuffer(l,o),f.length===0)i.bufferSubData(l,0,u);else{f.sort((d,g)=>d.start-g.start);let h=0;for(let d=1;d<f.length;d++){const g=f[h],v=f[d];v.start<=g.start+g.count+1?g.count=Math.max(g.count,v.start+v.count-g.start):(++h,f[h]=v)}f.length=h+1;for(let d=0,g=f.length;d<g;d++){const v=f[d];i.bufferSubData(l,v.start*u.BYTES_PER_ELEMENT,u,v.start,v.count)}c.clearUpdateRanges()}c.onUploadCallback()}function r(o){return o.isInterleavedBufferAttribute&&(o=o.data),e.get(o)}function s(o){o.isInterleavedBufferAttribute&&(o=o.data);const c=e.get(o);c&&(i.deleteBuffer(c.buffer),e.delete(o))}function a(o,c){if(o.isInterleavedBufferAttribute&&(o=o.data),o.isGLBufferAttribute){const u=e.get(o);(!u||u.version<o.version)&&e.set(o,{buffer:o.buffer,type:o.type,bytesPerElement:o.elementSize,version:o.version});return}const l=e.get(o);if(l===void 0)e.set(o,t(o,c));else if(l.version<o.version){if(l.size!==o.array.byteLength)throw new Error("THREE.WebGLAttributes: The size of the buffer attribute's array buffer does not match the original size. Resizing buffer attributes is not supported.");n(l.buffer,o,c),l.version=o.version}}return{get:r,remove:s,update:a}}var Q0=`#ifdef USE_ALPHAHASH
	if ( diffuseColor.a < getAlphaHashThreshold( vPosition ) ) discard;
#endif`,$0=`#ifdef USE_ALPHAHASH
	const float ALPHA_HASH_SCALE = 0.05;
	float hash2D( vec2 value ) {
		return fract( 1.0e4 * sin( 17.0 * value.x + 0.1 * value.y ) * ( 0.1 + abs( sin( 13.0 * value.y + value.x ) ) ) );
	}
	float hash3D( vec3 value ) {
		return hash2D( vec2( hash2D( value.xy ), value.z ) );
	}
	float getAlphaHashThreshold( vec3 position ) {
		float maxDeriv = max(
			length( dFdx( position.xyz ) ),
			length( dFdy( position.xyz ) )
		);
		float pixScale = 1.0 / ( ALPHA_HASH_SCALE * maxDeriv );
		vec2 pixScales = vec2(
			exp2( floor( log2( pixScale ) ) ),
			exp2( ceil( log2( pixScale ) ) )
		);
		vec2 alpha = vec2(
			hash3D( floor( pixScales.x * position.xyz ) ),
			hash3D( floor( pixScales.y * position.xyz ) )
		);
		float lerpFactor = fract( log2( pixScale ) );
		float x = ( 1.0 - lerpFactor ) * alpha.x + lerpFactor * alpha.y;
		float a = min( lerpFactor, 1.0 - lerpFactor );
		vec3 cases = vec3(
			x * x / ( 2.0 * a * ( 1.0 - a ) ),
			( x - 0.5 * a ) / ( 1.0 - a ),
			1.0 - ( ( 1.0 - x ) * ( 1.0 - x ) / ( 2.0 * a * ( 1.0 - a ) ) )
		);
		float threshold = ( x < ( 1.0 - a ) )
			? ( ( x < a ) ? cases.x : cases.y )
			: cases.z;
		return clamp( threshold , 1.0e-6, 1.0 );
	}
#endif`,ex=`#ifdef USE_ALPHAMAP
	diffuseColor.a *= texture2D( alphaMap, vAlphaMapUv ).g;
#endif`,tx=`#ifdef USE_ALPHAMAP
	uniform sampler2D alphaMap;
#endif`,nx=`#ifdef USE_ALPHATEST
	#ifdef ALPHA_TO_COVERAGE
	diffuseColor.a = smoothstep( alphaTest, alphaTest + fwidth( diffuseColor.a ), diffuseColor.a );
	if ( diffuseColor.a == 0.0 ) discard;
	#else
	if ( diffuseColor.a < alphaTest ) discard;
	#endif
#endif`,ix=`#ifdef USE_ALPHATEST
	uniform float alphaTest;
#endif`,rx=`#ifdef USE_AOMAP
	float ambientOcclusion = ( texture2D( aoMap, vAoMapUv ).r - 1.0 ) * aoMapIntensity + 1.0;
	reflectedLight.indirectDiffuse *= ambientOcclusion;
	#if defined( USE_CLEARCOAT ) 
		clearcoatSpecularIndirect *= ambientOcclusion;
	#endif
	#if defined( USE_SHEEN ) 
		sheenSpecularIndirect *= ambientOcclusion;
	#endif
	#if defined( USE_ENVMAP ) && defined( STANDARD )
		float dotNV = saturate( dot( geometryNormal, geometryViewDir ) );
		reflectedLight.indirectSpecular *= computeSpecularOcclusion( dotNV, ambientOcclusion, material.roughness );
	#endif
#endif`,sx=`#ifdef USE_AOMAP
	uniform sampler2D aoMap;
	uniform float aoMapIntensity;
#endif`,ax=`#ifdef USE_BATCHING
	#if ! defined( GL_ANGLE_multi_draw )
	#define gl_DrawID _gl_DrawID
	uniform int _gl_DrawID;
	#endif
	uniform highp sampler2D batchingTexture;
	uniform highp usampler2D batchingIdTexture;
	mat4 getBatchingMatrix( const in float i ) {
		int size = textureSize( batchingTexture, 0 ).x;
		int j = int( i ) * 4;
		int x = j % size;
		int y = j / size;
		vec4 v1 = texelFetch( batchingTexture, ivec2( x, y ), 0 );
		vec4 v2 = texelFetch( batchingTexture, ivec2( x + 1, y ), 0 );
		vec4 v3 = texelFetch( batchingTexture, ivec2( x + 2, y ), 0 );
		vec4 v4 = texelFetch( batchingTexture, ivec2( x + 3, y ), 0 );
		return mat4( v1, v2, v3, v4 );
	}
	float getIndirectIndex( const in int i ) {
		int size = textureSize( batchingIdTexture, 0 ).x;
		int x = i % size;
		int y = i / size;
		return float( texelFetch( batchingIdTexture, ivec2( x, y ), 0 ).r );
	}
#endif
#ifdef USE_BATCHING_COLOR
	uniform sampler2D batchingColorTexture;
	vec3 getBatchingColor( const in float i ) {
		int size = textureSize( batchingColorTexture, 0 ).x;
		int j = int( i );
		int x = j % size;
		int y = j / size;
		return texelFetch( batchingColorTexture, ivec2( x, y ), 0 ).rgb;
	}
#endif`,ox=`#ifdef USE_BATCHING
	mat4 batchingMatrix = getBatchingMatrix( getIndirectIndex( gl_DrawID ) );
#endif`,lx=`vec3 transformed = vec3( position );
#ifdef USE_ALPHAHASH
	vPosition = vec3( position );
#endif`,cx=`vec3 objectNormal = vec3( normal );
#ifdef USE_TANGENT
	vec3 objectTangent = vec3( tangent.xyz );
#endif`,ux=`float G_BlinnPhong_Implicit( ) {
	return 0.25;
}
float D_BlinnPhong( const in float shininess, const in float dotNH ) {
	return RECIPROCAL_PI * ( shininess * 0.5 + 1.0 ) * pow( dotNH, shininess );
}
vec3 BRDF_BlinnPhong( const in vec3 lightDir, const in vec3 viewDir, const in vec3 normal, const in vec3 specularColor, const in float shininess ) {
	vec3 halfDir = normalize( lightDir + viewDir );
	float dotNH = saturate( dot( normal, halfDir ) );
	float dotVH = saturate( dot( viewDir, halfDir ) );
	vec3 F = F_Schlick( specularColor, 1.0, dotVH );
	float G = G_BlinnPhong_Implicit( );
	float D = D_BlinnPhong( shininess, dotNH );
	return F * ( G * D );
} // validated`,fx=`#ifdef USE_IRIDESCENCE
	const mat3 XYZ_TO_REC709 = mat3(
		 3.2404542, -0.9692660,  0.0556434,
		-1.5371385,  1.8760108, -0.2040259,
		-0.4985314,  0.0415560,  1.0572252
	);
	vec3 Fresnel0ToIor( vec3 fresnel0 ) {
		vec3 sqrtF0 = sqrt( fresnel0 );
		return ( vec3( 1.0 ) + sqrtF0 ) / ( vec3( 1.0 ) - sqrtF0 );
	}
	vec3 IorToFresnel0( vec3 transmittedIor, float incidentIor ) {
		return pow2( ( transmittedIor - vec3( incidentIor ) ) / ( transmittedIor + vec3( incidentIor ) ) );
	}
	float IorToFresnel0( float transmittedIor, float incidentIor ) {
		return pow2( ( transmittedIor - incidentIor ) / ( transmittedIor + incidentIor ));
	}
	vec3 evalSensitivity( float OPD, vec3 shift ) {
		float phase = 2.0 * PI * OPD * 1.0e-9;
		vec3 val = vec3( 5.4856e-13, 4.4201e-13, 5.2481e-13 );
		vec3 pos = vec3( 1.6810e+06, 1.7953e+06, 2.2084e+06 );
		vec3 var = vec3( 4.3278e+09, 9.3046e+09, 6.6121e+09 );
		vec3 xyz = val * sqrt( 2.0 * PI * var ) * cos( pos * phase + shift ) * exp( - pow2( phase ) * var );
		xyz.x += 9.7470e-14 * sqrt( 2.0 * PI * 4.5282e+09 ) * cos( 2.2399e+06 * phase + shift[ 0 ] ) * exp( - 4.5282e+09 * pow2( phase ) );
		xyz /= 1.0685e-7;
		vec3 rgb = XYZ_TO_REC709 * xyz;
		return rgb;
	}
	vec3 evalIridescence( float outsideIOR, float eta2, float cosTheta1, float thinFilmThickness, vec3 baseF0 ) {
		vec3 I;
		float iridescenceIOR = mix( outsideIOR, eta2, smoothstep( 0.0, 0.03, thinFilmThickness ) );
		float sinTheta2Sq = pow2( outsideIOR / iridescenceIOR ) * ( 1.0 - pow2( cosTheta1 ) );
		float cosTheta2Sq = 1.0 - sinTheta2Sq;
		if ( cosTheta2Sq < 0.0 ) {
			return vec3( 1.0 );
		}
		float cosTheta2 = sqrt( cosTheta2Sq );
		float R0 = IorToFresnel0( iridescenceIOR, outsideIOR );
		float R12 = F_Schlick( R0, 1.0, cosTheta1 );
		float T121 = 1.0 - R12;
		float phi12 = 0.0;
		if ( iridescenceIOR < outsideIOR ) phi12 = PI;
		float phi21 = PI - phi12;
		vec3 baseIOR = Fresnel0ToIor( clamp( baseF0, 0.0, 0.9999 ) );		vec3 R1 = IorToFresnel0( baseIOR, iridescenceIOR );
		vec3 R23 = F_Schlick( R1, 1.0, cosTheta2 );
		vec3 phi23 = vec3( 0.0 );
		if ( baseIOR[ 0 ] < iridescenceIOR ) phi23[ 0 ] = PI;
		if ( baseIOR[ 1 ] < iridescenceIOR ) phi23[ 1 ] = PI;
		if ( baseIOR[ 2 ] < iridescenceIOR ) phi23[ 2 ] = PI;
		float OPD = 2.0 * iridescenceIOR * thinFilmThickness * cosTheta2;
		vec3 phi = vec3( phi21 ) + phi23;
		vec3 R123 = clamp( R12 * R23, 1e-5, 0.9999 );
		vec3 r123 = sqrt( R123 );
		vec3 Rs = pow2( T121 ) * R23 / ( vec3( 1.0 ) - R123 );
		vec3 C0 = R12 + Rs;
		I = C0;
		vec3 Cm = Rs - T121;
		for ( int m = 1; m <= 2; ++ m ) {
			Cm *= r123;
			vec3 Sm = 2.0 * evalSensitivity( float( m ) * OPD, float( m ) * phi );
			I += Cm * Sm;
		}
		return max( I, vec3( 0.0 ) );
	}
#endif`,hx=`#ifdef USE_BUMPMAP
	uniform sampler2D bumpMap;
	uniform float bumpScale;
	vec2 dHdxy_fwd() {
		vec2 dSTdx = dFdx( vBumpMapUv );
		vec2 dSTdy = dFdy( vBumpMapUv );
		float Hll = bumpScale * texture2D( bumpMap, vBumpMapUv ).x;
		float dBx = bumpScale * texture2D( bumpMap, vBumpMapUv + dSTdx ).x - Hll;
		float dBy = bumpScale * texture2D( bumpMap, vBumpMapUv + dSTdy ).x - Hll;
		return vec2( dBx, dBy );
	}
	vec3 perturbNormalArb( vec3 surf_pos, vec3 surf_norm, vec2 dHdxy, float faceDirection ) {
		vec3 vSigmaX = normalize( dFdx( surf_pos.xyz ) );
		vec3 vSigmaY = normalize( dFdy( surf_pos.xyz ) );
		vec3 vN = surf_norm;
		vec3 R1 = cross( vSigmaY, vN );
		vec3 R2 = cross( vN, vSigmaX );
		float fDet = dot( vSigmaX, R1 ) * faceDirection;
		vec3 vGrad = sign( fDet ) * ( dHdxy.x * R1 + dHdxy.y * R2 );
		return normalize( abs( fDet ) * surf_norm - vGrad );
	}
#endif`,dx=`#if NUM_CLIPPING_PLANES > 0
	vec4 plane;
	#ifdef ALPHA_TO_COVERAGE
		float distanceToPlane, distanceGradient;
		float clipOpacity = 1.0;
		#pragma unroll_loop_start
		for ( int i = 0; i < UNION_CLIPPING_PLANES; i ++ ) {
			plane = clippingPlanes[ i ];
			distanceToPlane = - dot( vClipPosition, plane.xyz ) + plane.w;
			distanceGradient = fwidth( distanceToPlane ) / 2.0;
			clipOpacity *= smoothstep( - distanceGradient, distanceGradient, distanceToPlane );
			if ( clipOpacity == 0.0 ) discard;
		}
		#pragma unroll_loop_end
		#if UNION_CLIPPING_PLANES < NUM_CLIPPING_PLANES
			float unionClipOpacity = 1.0;
			#pragma unroll_loop_start
			for ( int i = UNION_CLIPPING_PLANES; i < NUM_CLIPPING_PLANES; i ++ ) {
				plane = clippingPlanes[ i ];
				distanceToPlane = - dot( vClipPosition, plane.xyz ) + plane.w;
				distanceGradient = fwidth( distanceToPlane ) / 2.0;
				unionClipOpacity *= 1.0 - smoothstep( - distanceGradient, distanceGradient, distanceToPlane );
			}
			#pragma unroll_loop_end
			clipOpacity *= 1.0 - unionClipOpacity;
		#endif
		diffuseColor.a *= clipOpacity;
		if ( diffuseColor.a == 0.0 ) discard;
	#else
		#pragma unroll_loop_start
		for ( int i = 0; i < UNION_CLIPPING_PLANES; i ++ ) {
			plane = clippingPlanes[ i ];
			if ( dot( vClipPosition, plane.xyz ) > plane.w ) discard;
		}
		#pragma unroll_loop_end
		#if UNION_CLIPPING_PLANES < NUM_CLIPPING_PLANES
			bool clipped = true;
			#pragma unroll_loop_start
			for ( int i = UNION_CLIPPING_PLANES; i < NUM_CLIPPING_PLANES; i ++ ) {
				plane = clippingPlanes[ i ];
				clipped = ( dot( vClipPosition, plane.xyz ) > plane.w ) && clipped;
			}
			#pragma unroll_loop_end
			if ( clipped ) discard;
		#endif
	#endif
#endif`,px=`#if NUM_CLIPPING_PLANES > 0
	varying vec3 vClipPosition;
	uniform vec4 clippingPlanes[ NUM_CLIPPING_PLANES ];
#endif`,mx=`#if NUM_CLIPPING_PLANES > 0
	varying vec3 vClipPosition;
#endif`,gx=`#if NUM_CLIPPING_PLANES > 0
	vClipPosition = - mvPosition.xyz;
#endif`,vx=`#if defined( USE_COLOR_ALPHA )
	diffuseColor *= vColor;
#elif defined( USE_COLOR )
	diffuseColor.rgb *= vColor;
#endif`,_x=`#if defined( USE_COLOR_ALPHA )
	varying vec4 vColor;
#elif defined( USE_COLOR )
	varying vec3 vColor;
#endif`,xx=`#if defined( USE_COLOR_ALPHA )
	varying vec4 vColor;
#elif defined( USE_COLOR ) || defined( USE_INSTANCING_COLOR ) || defined( USE_BATCHING_COLOR )
	varying vec3 vColor;
#endif`,Mx=`#if defined( USE_COLOR_ALPHA )
	vColor = vec4( 1.0 );
#elif defined( USE_COLOR ) || defined( USE_INSTANCING_COLOR ) || defined( USE_BATCHING_COLOR )
	vColor = vec3( 1.0 );
#endif
#ifdef USE_COLOR
	vColor *= color;
#endif
#ifdef USE_INSTANCING_COLOR
	vColor.xyz *= instanceColor.xyz;
#endif
#ifdef USE_BATCHING_COLOR
	vec3 batchingColor = getBatchingColor( getIndirectIndex( gl_DrawID ) );
	vColor.xyz *= batchingColor.xyz;
#endif`,Sx=`#define PI 3.141592653589793
#define PI2 6.283185307179586
#define PI_HALF 1.5707963267948966
#define RECIPROCAL_PI 0.3183098861837907
#define RECIPROCAL_PI2 0.15915494309189535
#define EPSILON 1e-6
#ifndef saturate
#define saturate( a ) clamp( a, 0.0, 1.0 )
#endif
#define whiteComplement( a ) ( 1.0 - saturate( a ) )
float pow2( const in float x ) { return x*x; }
vec3 pow2( const in vec3 x ) { return x*x; }
float pow3( const in float x ) { return x*x*x; }
float pow4( const in float x ) { float x2 = x*x; return x2*x2; }
float max3( const in vec3 v ) { return max( max( v.x, v.y ), v.z ); }
float average( const in vec3 v ) { return dot( v, vec3( 0.3333333 ) ); }
highp float rand( const in vec2 uv ) {
	const highp float a = 12.9898, b = 78.233, c = 43758.5453;
	highp float dt = dot( uv.xy, vec2( a,b ) ), sn = mod( dt, PI );
	return fract( sin( sn ) * c );
}
#ifdef HIGH_PRECISION
	float precisionSafeLength( vec3 v ) { return length( v ); }
#else
	float precisionSafeLength( vec3 v ) {
		float maxComponent = max3( abs( v ) );
		return length( v / maxComponent ) * maxComponent;
	}
#endif
struct IncidentLight {
	vec3 color;
	vec3 direction;
	bool visible;
};
struct ReflectedLight {
	vec3 directDiffuse;
	vec3 directSpecular;
	vec3 indirectDiffuse;
	vec3 indirectSpecular;
};
#ifdef USE_ALPHAHASH
	varying vec3 vPosition;
#endif
vec3 transformDirection( in vec3 dir, in mat4 matrix ) {
	return normalize( ( matrix * vec4( dir, 0.0 ) ).xyz );
}
vec3 inverseTransformDirection( in vec3 dir, in mat4 matrix ) {
	return normalize( ( vec4( dir, 0.0 ) * matrix ).xyz );
}
mat3 transposeMat3( const in mat3 m ) {
	mat3 tmp;
	tmp[ 0 ] = vec3( m[ 0 ].x, m[ 1 ].x, m[ 2 ].x );
	tmp[ 1 ] = vec3( m[ 0 ].y, m[ 1 ].y, m[ 2 ].y );
	tmp[ 2 ] = vec3( m[ 0 ].z, m[ 1 ].z, m[ 2 ].z );
	return tmp;
}
bool isPerspectiveMatrix( mat4 m ) {
	return m[ 2 ][ 3 ] == - 1.0;
}
vec2 equirectUv( in vec3 dir ) {
	float u = atan( dir.z, dir.x ) * RECIPROCAL_PI2 + 0.5;
	float v = asin( clamp( dir.y, - 1.0, 1.0 ) ) * RECIPROCAL_PI + 0.5;
	return vec2( u, v );
}
vec3 BRDF_Lambert( const in vec3 diffuseColor ) {
	return RECIPROCAL_PI * diffuseColor;
}
vec3 F_Schlick( const in vec3 f0, const in float f90, const in float dotVH ) {
	float fresnel = exp2( ( - 5.55473 * dotVH - 6.98316 ) * dotVH );
	return f0 * ( 1.0 - fresnel ) + ( f90 * fresnel );
}
float F_Schlick( const in float f0, const in float f90, const in float dotVH ) {
	float fresnel = exp2( ( - 5.55473 * dotVH - 6.98316 ) * dotVH );
	return f0 * ( 1.0 - fresnel ) + ( f90 * fresnel );
} // validated`,Ex=`#ifdef ENVMAP_TYPE_CUBE_UV
	#define cubeUV_minMipLevel 4.0
	#define cubeUV_minTileSize 16.0
	float getFace( vec3 direction ) {
		vec3 absDirection = abs( direction );
		float face = - 1.0;
		if ( absDirection.x > absDirection.z ) {
			if ( absDirection.x > absDirection.y )
				face = direction.x > 0.0 ? 0.0 : 3.0;
			else
				face = direction.y > 0.0 ? 1.0 : 4.0;
		} else {
			if ( absDirection.z > absDirection.y )
				face = direction.z > 0.0 ? 2.0 : 5.0;
			else
				face = direction.y > 0.0 ? 1.0 : 4.0;
		}
		return face;
	}
	vec2 getUV( vec3 direction, float face ) {
		vec2 uv;
		if ( face == 0.0 ) {
			uv = vec2( direction.z, direction.y ) / abs( direction.x );
		} else if ( face == 1.0 ) {
			uv = vec2( - direction.x, - direction.z ) / abs( direction.y );
		} else if ( face == 2.0 ) {
			uv = vec2( - direction.x, direction.y ) / abs( direction.z );
		} else if ( face == 3.0 ) {
			uv = vec2( - direction.z, direction.y ) / abs( direction.x );
		} else if ( face == 4.0 ) {
			uv = vec2( - direction.x, direction.z ) / abs( direction.y );
		} else {
			uv = vec2( direction.x, direction.y ) / abs( direction.z );
		}
		return 0.5 * ( uv + 1.0 );
	}
	vec3 bilinearCubeUV( sampler2D envMap, vec3 direction, float mipInt ) {
		float face = getFace( direction );
		float filterInt = max( cubeUV_minMipLevel - mipInt, 0.0 );
		mipInt = max( mipInt, cubeUV_minMipLevel );
		float faceSize = exp2( mipInt );
		highp vec2 uv = getUV( direction, face ) * ( faceSize - 2.0 ) + 1.0;
		if ( face > 2.0 ) {
			uv.y += faceSize;
			face -= 3.0;
		}
		uv.x += face * faceSize;
		uv.x += filterInt * 3.0 * cubeUV_minTileSize;
		uv.y += 4.0 * ( exp2( CUBEUV_MAX_MIP ) - faceSize );
		uv.x *= CUBEUV_TEXEL_WIDTH;
		uv.y *= CUBEUV_TEXEL_HEIGHT;
		#ifdef texture2DGradEXT
			return texture2DGradEXT( envMap, uv, vec2( 0.0 ), vec2( 0.0 ) ).rgb;
		#else
			return texture2D( envMap, uv ).rgb;
		#endif
	}
	#define cubeUV_r0 1.0
	#define cubeUV_m0 - 2.0
	#define cubeUV_r1 0.8
	#define cubeUV_m1 - 1.0
	#define cubeUV_r4 0.4
	#define cubeUV_m4 2.0
	#define cubeUV_r5 0.305
	#define cubeUV_m5 3.0
	#define cubeUV_r6 0.21
	#define cubeUV_m6 4.0
	float roughnessToMip( float roughness ) {
		float mip = 0.0;
		if ( roughness >= cubeUV_r1 ) {
			mip = ( cubeUV_r0 - roughness ) * ( cubeUV_m1 - cubeUV_m0 ) / ( cubeUV_r0 - cubeUV_r1 ) + cubeUV_m0;
		} else if ( roughness >= cubeUV_r4 ) {
			mip = ( cubeUV_r1 - roughness ) * ( cubeUV_m4 - cubeUV_m1 ) / ( cubeUV_r1 - cubeUV_r4 ) + cubeUV_m1;
		} else if ( roughness >= cubeUV_r5 ) {
			mip = ( cubeUV_r4 - roughness ) * ( cubeUV_m5 - cubeUV_m4 ) / ( cubeUV_r4 - cubeUV_r5 ) + cubeUV_m4;
		} else if ( roughness >= cubeUV_r6 ) {
			mip = ( cubeUV_r5 - roughness ) * ( cubeUV_m6 - cubeUV_m5 ) / ( cubeUV_r5 - cubeUV_r6 ) + cubeUV_m5;
		} else {
			mip = - 2.0 * log2( 1.16 * roughness );		}
		return mip;
	}
	vec4 textureCubeUV( sampler2D envMap, vec3 sampleDir, float roughness ) {
		float mip = clamp( roughnessToMip( roughness ), cubeUV_m0, CUBEUV_MAX_MIP );
		float mipF = fract( mip );
		float mipInt = floor( mip );
		vec3 color0 = bilinearCubeUV( envMap, sampleDir, mipInt );
		if ( mipF == 0.0 ) {
			return vec4( color0, 1.0 );
		} else {
			vec3 color1 = bilinearCubeUV( envMap, sampleDir, mipInt + 1.0 );
			return vec4( mix( color0, color1, mipF ), 1.0 );
		}
	}
#endif`,yx=`vec3 transformedNormal = objectNormal;
#ifdef USE_TANGENT
	vec3 transformedTangent = objectTangent;
#endif
#ifdef USE_BATCHING
	mat3 bm = mat3( batchingMatrix );
	transformedNormal /= vec3( dot( bm[ 0 ], bm[ 0 ] ), dot( bm[ 1 ], bm[ 1 ] ), dot( bm[ 2 ], bm[ 2 ] ) );
	transformedNormal = bm * transformedNormal;
	#ifdef USE_TANGENT
		transformedTangent = bm * transformedTangent;
	#endif
#endif
#ifdef USE_INSTANCING
	mat3 im = mat3( instanceMatrix );
	transformedNormal /= vec3( dot( im[ 0 ], im[ 0 ] ), dot( im[ 1 ], im[ 1 ] ), dot( im[ 2 ], im[ 2 ] ) );
	transformedNormal = im * transformedNormal;
	#ifdef USE_TANGENT
		transformedTangent = im * transformedTangent;
	#endif
#endif
transformedNormal = normalMatrix * transformedNormal;
#ifdef FLIP_SIDED
	transformedNormal = - transformedNormal;
#endif
#ifdef USE_TANGENT
	transformedTangent = ( modelViewMatrix * vec4( transformedTangent, 0.0 ) ).xyz;
	#ifdef FLIP_SIDED
		transformedTangent = - transformedTangent;
	#endif
#endif`,Tx=`#ifdef USE_DISPLACEMENTMAP
	uniform sampler2D displacementMap;
	uniform float displacementScale;
	uniform float displacementBias;
#endif`,Ax=`#ifdef USE_DISPLACEMENTMAP
	transformed += normalize( objectNormal ) * ( texture2D( displacementMap, vDisplacementMapUv ).x * displacementScale + displacementBias );
#endif`,bx=`#ifdef USE_EMISSIVEMAP
	vec4 emissiveColor = texture2D( emissiveMap, vEmissiveMapUv );
	#ifdef DECODE_VIDEO_TEXTURE_EMISSIVE
		emissiveColor = sRGBTransferEOTF( emissiveColor );
	#endif
	totalEmissiveRadiance *= emissiveColor.rgb;
#endif`,wx=`#ifdef USE_EMISSIVEMAP
	uniform sampler2D emissiveMap;
#endif`,Rx="gl_FragColor = linearToOutputTexel( gl_FragColor );",Cx=`vec4 LinearTransferOETF( in vec4 value ) {
	return value;
}
vec4 sRGBTransferEOTF( in vec4 value ) {
	return vec4( mix( pow( value.rgb * 0.9478672986 + vec3( 0.0521327014 ), vec3( 2.4 ) ), value.rgb * 0.0773993808, vec3( lessThanEqual( value.rgb, vec3( 0.04045 ) ) ) ), value.a );
}
vec4 sRGBTransferOETF( in vec4 value ) {
	return vec4( mix( pow( value.rgb, vec3( 0.41666 ) ) * 1.055 - vec3( 0.055 ), value.rgb * 12.92, vec3( lessThanEqual( value.rgb, vec3( 0.0031308 ) ) ) ), value.a );
}`,Ix=`#ifdef USE_ENVMAP
	#ifdef ENV_WORLDPOS
		vec3 cameraToFrag;
		if ( isOrthographic ) {
			cameraToFrag = normalize( vec3( - viewMatrix[ 0 ][ 2 ], - viewMatrix[ 1 ][ 2 ], - viewMatrix[ 2 ][ 2 ] ) );
		} else {
			cameraToFrag = normalize( vWorldPosition - cameraPosition );
		}
		vec3 worldNormal = inverseTransformDirection( normal, viewMatrix );
		#ifdef ENVMAP_MODE_REFLECTION
			vec3 reflectVec = reflect( cameraToFrag, worldNormal );
		#else
			vec3 reflectVec = refract( cameraToFrag, worldNormal, refractionRatio );
		#endif
	#else
		vec3 reflectVec = vReflect;
	#endif
	#ifdef ENVMAP_TYPE_CUBE
		vec4 envColor = textureCube( envMap, envMapRotation * vec3( flipEnvMap * reflectVec.x, reflectVec.yz ) );
	#else
		vec4 envColor = vec4( 0.0 );
	#endif
	#ifdef ENVMAP_BLENDING_MULTIPLY
		outgoingLight = mix( outgoingLight, outgoingLight * envColor.xyz, specularStrength * reflectivity );
	#elif defined( ENVMAP_BLENDING_MIX )
		outgoingLight = mix( outgoingLight, envColor.xyz, specularStrength * reflectivity );
	#elif defined( ENVMAP_BLENDING_ADD )
		outgoingLight += envColor.xyz * specularStrength * reflectivity;
	#endif
#endif`,Px=`#ifdef USE_ENVMAP
	uniform float envMapIntensity;
	uniform float flipEnvMap;
	uniform mat3 envMapRotation;
	#ifdef ENVMAP_TYPE_CUBE
		uniform samplerCube envMap;
	#else
		uniform sampler2D envMap;
	#endif
	
#endif`,Dx=`#ifdef USE_ENVMAP
	uniform float reflectivity;
	#if defined( USE_BUMPMAP ) || defined( USE_NORMALMAP ) || defined( PHONG ) || defined( LAMBERT )
		#define ENV_WORLDPOS
	#endif
	#ifdef ENV_WORLDPOS
		varying vec3 vWorldPosition;
		uniform float refractionRatio;
	#else
		varying vec3 vReflect;
	#endif
#endif`,Lx=`#ifdef USE_ENVMAP
	#if defined( USE_BUMPMAP ) || defined( USE_NORMALMAP ) || defined( PHONG ) || defined( LAMBERT )
		#define ENV_WORLDPOS
	#endif
	#ifdef ENV_WORLDPOS
		
		varying vec3 vWorldPosition;
	#else
		varying vec3 vReflect;
		uniform float refractionRatio;
	#endif
#endif`,Nx=`#ifdef USE_ENVMAP
	#ifdef ENV_WORLDPOS
		vWorldPosition = worldPosition.xyz;
	#else
		vec3 cameraToVertex;
		if ( isOrthographic ) {
			cameraToVertex = normalize( vec3( - viewMatrix[ 0 ][ 2 ], - viewMatrix[ 1 ][ 2 ], - viewMatrix[ 2 ][ 2 ] ) );
		} else {
			cameraToVertex = normalize( worldPosition.xyz - cameraPosition );
		}
		vec3 worldNormal = inverseTransformDirection( transformedNormal, viewMatrix );
		#ifdef ENVMAP_MODE_REFLECTION
			vReflect = reflect( cameraToVertex, worldNormal );
		#else
			vReflect = refract( cameraToVertex, worldNormal, refractionRatio );
		#endif
	#endif
#endif`,Ux=`#ifdef USE_FOG
	vFogDepth = - mvPosition.z;
#endif`,Ox=`#ifdef USE_FOG
	varying float vFogDepth;
#endif`,Fx=`#ifdef USE_FOG
	#ifdef FOG_EXP2
		float fogFactor = 1.0 - exp( - fogDensity * fogDensity * vFogDepth * vFogDepth );
	#else
		float fogFactor = smoothstep( fogNear, fogFar, vFogDepth );
	#endif
	gl_FragColor.rgb = mix( gl_FragColor.rgb, fogColor, fogFactor );
#endif`,Bx=`#ifdef USE_FOG
	uniform vec3 fogColor;
	varying float vFogDepth;
	#ifdef FOG_EXP2
		uniform float fogDensity;
	#else
		uniform float fogNear;
		uniform float fogFar;
	#endif
#endif`,kx=`#ifdef USE_GRADIENTMAP
	uniform sampler2D gradientMap;
#endif
vec3 getGradientIrradiance( vec3 normal, vec3 lightDirection ) {
	float dotNL = dot( normal, lightDirection );
	vec2 coord = vec2( dotNL * 0.5 + 0.5, 0.0 );
	#ifdef USE_GRADIENTMAP
		return vec3( texture2D( gradientMap, coord ).r );
	#else
		vec2 fw = fwidth( coord ) * 0.5;
		return mix( vec3( 0.7 ), vec3( 1.0 ), smoothstep( 0.7 - fw.x, 0.7 + fw.x, coord.x ) );
	#endif
}`,zx=`#ifdef USE_LIGHTMAP
	uniform sampler2D lightMap;
	uniform float lightMapIntensity;
#endif`,Hx=`LambertMaterial material;
material.diffuseColor = diffuseColor.rgb;
material.specularStrength = specularStrength;`,Gx=`varying vec3 vViewPosition;
struct LambertMaterial {
	vec3 diffuseColor;
	float specularStrength;
};
void RE_Direct_Lambert( const in IncidentLight directLight, const in vec3 geometryPosition, const in vec3 geometryNormal, const in vec3 geometryViewDir, const in vec3 geometryClearcoatNormal, const in LambertMaterial material, inout ReflectedLight reflectedLight ) {
	float dotNL = saturate( dot( geometryNormal, directLight.direction ) );
	vec3 irradiance = dotNL * directLight.color;
	reflectedLight.directDiffuse += irradiance * BRDF_Lambert( material.diffuseColor );
}
void RE_IndirectDiffuse_Lambert( const in vec3 irradiance, const in vec3 geometryPosition, const in vec3 geometryNormal, const in vec3 geometryViewDir, const in vec3 geometryClearcoatNormal, const in LambertMaterial material, inout ReflectedLight reflectedLight ) {
	reflectedLight.indirectDiffuse += irradiance * BRDF_Lambert( material.diffuseColor );
}
#define RE_Direct				RE_Direct_Lambert
#define RE_IndirectDiffuse		RE_IndirectDiffuse_Lambert`,Vx=`uniform bool receiveShadow;
uniform vec3 ambientLightColor;
#if defined( USE_LIGHT_PROBES )
	uniform vec3 lightProbe[ 9 ];
#endif
vec3 shGetIrradianceAt( in vec3 normal, in vec3 shCoefficients[ 9 ] ) {
	float x = normal.x, y = normal.y, z = normal.z;
	vec3 result = shCoefficients[ 0 ] * 0.886227;
	result += shCoefficients[ 1 ] * 2.0 * 0.511664 * y;
	result += shCoefficients[ 2 ] * 2.0 * 0.511664 * z;
	result += shCoefficients[ 3 ] * 2.0 * 0.511664 * x;
	result += shCoefficients[ 4 ] * 2.0 * 0.429043 * x * y;
	result += shCoefficients[ 5 ] * 2.0 * 0.429043 * y * z;
	result += shCoefficients[ 6 ] * ( 0.743125 * z * z - 0.247708 );
	result += shCoefficients[ 7 ] * 2.0 * 0.429043 * x * z;
	result += shCoefficients[ 8 ] * 0.429043 * ( x * x - y * y );
	return result;
}
vec3 getLightProbeIrradiance( const in vec3 lightProbe[ 9 ], const in vec3 normal ) {
	vec3 worldNormal = inverseTransformDirection( normal, viewMatrix );
	vec3 irradiance = shGetIrradianceAt( worldNormal, lightProbe );
	return irradiance;
}
vec3 getAmbientLightIrradiance( const in vec3 ambientLightColor ) {
	vec3 irradiance = ambientLightColor;
	return irradiance;
}
float getDistanceAttenuation( const in float lightDistance, const in float cutoffDistance, const in float decayExponent ) {
	float distanceFalloff = 1.0 / max( pow( lightDistance, decayExponent ), 0.01 );
	if ( cutoffDistance > 0.0 ) {
		distanceFalloff *= pow2( saturate( 1.0 - pow4( lightDistance / cutoffDistance ) ) );
	}
	return distanceFalloff;
}
float getSpotAttenuation( const in float coneCosine, const in float penumbraCosine, const in float angleCosine ) {
	return smoothstep( coneCosine, penumbraCosine, angleCosine );
}
#if NUM_DIR_LIGHTS > 0
	struct DirectionalLight {
		vec3 direction;
		vec3 color;
	};
	uniform DirectionalLight directionalLights[ NUM_DIR_LIGHTS ];
	void getDirectionalLightInfo( const in DirectionalLight directionalLight, out IncidentLight light ) {
		light.color = directionalLight.color;
		light.direction = directionalLight.direction;
		light.visible = true;
	}
#endif
#if NUM_POINT_LIGHTS > 0
	struct PointLight {
		vec3 position;
		vec3 color;
		float distance;
		float decay;
	};
	uniform PointLight pointLights[ NUM_POINT_LIGHTS ];
	void getPointLightInfo( const in PointLight pointLight, const in vec3 geometryPosition, out IncidentLight light ) {
		vec3 lVector = pointLight.position - geometryPosition;
		light.direction = normalize( lVector );
		float lightDistance = length( lVector );
		light.color = pointLight.color;
		light.color *= getDistanceAttenuation( lightDistance, pointLight.distance, pointLight.decay );
		light.visible = ( light.color != vec3( 0.0 ) );
	}
#endif
#if NUM_SPOT_LIGHTS > 0
	struct SpotLight {
		vec3 position;
		vec3 direction;
		vec3 color;
		float distance;
		float decay;
		float coneCos;
		float penumbraCos;
	};
	uniform SpotLight spotLights[ NUM_SPOT_LIGHTS ];
	void getSpotLightInfo( const in SpotLight spotLight, const in vec3 geometryPosition, out IncidentLight light ) {
		vec3 lVector = spotLight.position - geometryPosition;
		light.direction = normalize( lVector );
		float angleCos = dot( light.direction, spotLight.direction );
		float spotAttenuation = getSpotAttenuation( spotLight.coneCos, spotLight.penumbraCos, angleCos );
		if ( spotAttenuation > 0.0 ) {
			float lightDistance = length( lVector );
			light.color = spotLight.color * spotAttenuation;
			light.color *= getDistanceAttenuation( lightDistance, spotLight.distance, spotLight.decay );
			light.visible = ( light.color != vec3( 0.0 ) );
		} else {
			light.color = vec3( 0.0 );
			light.visible = false;
		}
	}
#endif
#if NUM_RECT_AREA_LIGHTS > 0
	struct RectAreaLight {
		vec3 color;
		vec3 position;
		vec3 halfWidth;
		vec3 halfHeight;
	};
	uniform sampler2D ltc_1;	uniform sampler2D ltc_2;
	uniform RectAreaLight rectAreaLights[ NUM_RECT_AREA_LIGHTS ];
#endif
#if NUM_HEMI_LIGHTS > 0
	struct HemisphereLight {
		vec3 direction;
		vec3 skyColor;
		vec3 groundColor;
	};
	uniform HemisphereLight hemisphereLights[ NUM_HEMI_LIGHTS ];
	vec3 getHemisphereLightIrradiance( const in HemisphereLight hemiLight, const in vec3 normal ) {
		float dotNL = dot( normal, hemiLight.direction );
		float hemiDiffuseWeight = 0.5 * dotNL + 0.5;
		vec3 irradiance = mix( hemiLight.groundColor, hemiLight.skyColor, hemiDiffuseWeight );
		return irradiance;
	}
#endif`,Wx=`#ifdef USE_ENVMAP
	vec3 getIBLIrradiance( const in vec3 normal ) {
		#ifdef ENVMAP_TYPE_CUBE_UV
			vec3 worldNormal = inverseTransformDirection( normal, viewMatrix );
			vec4 envMapColor = textureCubeUV( envMap, envMapRotation * worldNormal, 1.0 );
			return PI * envMapColor.rgb * envMapIntensity;
		#else
			return vec3( 0.0 );
		#endif
	}
	vec3 getIBLRadiance( const in vec3 viewDir, const in vec3 normal, const in float roughness ) {
		#ifdef ENVMAP_TYPE_CUBE_UV
			vec3 reflectVec = reflect( - viewDir, normal );
			reflectVec = normalize( mix( reflectVec, normal, roughness * roughness) );
			reflectVec = inverseTransformDirection( reflectVec, viewMatrix );
			vec4 envMapColor = textureCubeUV( envMap, envMapRotation * reflectVec, roughness );
			return envMapColor.rgb * envMapIntensity;
		#else
			return vec3( 0.0 );
		#endif
	}
	#ifdef USE_ANISOTROPY
		vec3 getIBLAnisotropyRadiance( const in vec3 viewDir, const in vec3 normal, const in float roughness, const in vec3 bitangent, const in float anisotropy ) {
			#ifdef ENVMAP_TYPE_CUBE_UV
				vec3 bentNormal = cross( bitangent, viewDir );
				bentNormal = normalize( cross( bentNormal, bitangent ) );
				bentNormal = normalize( mix( bentNormal, normal, pow2( pow2( 1.0 - anisotropy * ( 1.0 - roughness ) ) ) ) );
				return getIBLRadiance( viewDir, bentNormal, roughness );
			#else
				return vec3( 0.0 );
			#endif
		}
	#endif
#endif`,Xx=`ToonMaterial material;
material.diffuseColor = diffuseColor.rgb;`,Yx=`varying vec3 vViewPosition;
struct ToonMaterial {
	vec3 diffuseColor;
};
void RE_Direct_Toon( const in IncidentLight directLight, const in vec3 geometryPosition, const in vec3 geometryNormal, const in vec3 geometryViewDir, const in vec3 geometryClearcoatNormal, const in ToonMaterial material, inout ReflectedLight reflectedLight ) {
	vec3 irradiance = getGradientIrradiance( geometryNormal, directLight.direction ) * directLight.color;
	reflectedLight.directDiffuse += irradiance * BRDF_Lambert( material.diffuseColor );
}
void RE_IndirectDiffuse_Toon( const in vec3 irradiance, const in vec3 geometryPosition, const in vec3 geometryNormal, const in vec3 geometryViewDir, const in vec3 geometryClearcoatNormal, const in ToonMaterial material, inout ReflectedLight reflectedLight ) {
	reflectedLight.indirectDiffuse += irradiance * BRDF_Lambert( material.diffuseColor );
}
#define RE_Direct				RE_Direct_Toon
#define RE_IndirectDiffuse		RE_IndirectDiffuse_Toon`,jx=`BlinnPhongMaterial material;
material.diffuseColor = diffuseColor.rgb;
material.specularColor = specular;
material.specularShininess = shininess;
material.specularStrength = specularStrength;`,Zx=`varying vec3 vViewPosition;
struct BlinnPhongMaterial {
	vec3 diffuseColor;
	vec3 specularColor;
	float specularShininess;
	float specularStrength;
};
void RE_Direct_BlinnPhong( const in IncidentLight directLight, const in vec3 geometryPosition, const in vec3 geometryNormal, const in vec3 geometryViewDir, const in vec3 geometryClearcoatNormal, const in BlinnPhongMaterial material, inout ReflectedLight reflectedLight ) {
	float dotNL = saturate( dot( geometryNormal, directLight.direction ) );
	vec3 irradiance = dotNL * directLight.color;
	reflectedLight.directDiffuse += irradiance * BRDF_Lambert( material.diffuseColor );
	reflectedLight.directSpecular += irradiance * BRDF_BlinnPhong( directLight.direction, geometryViewDir, geometryNormal, material.specularColor, material.specularShininess ) * material.specularStrength;
}
void RE_IndirectDiffuse_BlinnPhong( const in vec3 irradiance, const in vec3 geometryPosition, const in vec3 geometryNormal, const in vec3 geometryViewDir, const in vec3 geometryClearcoatNormal, const in BlinnPhongMaterial material, inout ReflectedLight reflectedLight ) {
	reflectedLight.indirectDiffuse += irradiance * BRDF_Lambert( material.diffuseColor );
}
#define RE_Direct				RE_Direct_BlinnPhong
#define RE_IndirectDiffuse		RE_IndirectDiffuse_BlinnPhong`,qx=`PhysicalMaterial material;
material.diffuseColor = diffuseColor.rgb * ( 1.0 - metalnessFactor );
vec3 dxy = max( abs( dFdx( nonPerturbedNormal ) ), abs( dFdy( nonPerturbedNormal ) ) );
float geometryRoughness = max( max( dxy.x, dxy.y ), dxy.z );
material.roughness = max( roughnessFactor, 0.0525 );material.roughness += geometryRoughness;
material.roughness = min( material.roughness, 1.0 );
#ifdef IOR
	material.ior = ior;
	#ifdef USE_SPECULAR
		float specularIntensityFactor = specularIntensity;
		vec3 specularColorFactor = specularColor;
		#ifdef USE_SPECULAR_COLORMAP
			specularColorFactor *= texture2D( specularColorMap, vSpecularColorMapUv ).rgb;
		#endif
		#ifdef USE_SPECULAR_INTENSITYMAP
			specularIntensityFactor *= texture2D( specularIntensityMap, vSpecularIntensityMapUv ).a;
		#endif
		material.specularF90 = mix( specularIntensityFactor, 1.0, metalnessFactor );
	#else
		float specularIntensityFactor = 1.0;
		vec3 specularColorFactor = vec3( 1.0 );
		material.specularF90 = 1.0;
	#endif
	material.specularColor = mix( min( pow2( ( material.ior - 1.0 ) / ( material.ior + 1.0 ) ) * specularColorFactor, vec3( 1.0 ) ) * specularIntensityFactor, diffuseColor.rgb, metalnessFactor );
#else
	material.specularColor = mix( vec3( 0.04 ), diffuseColor.rgb, metalnessFactor );
	material.specularF90 = 1.0;
#endif
#ifdef USE_CLEARCOAT
	material.clearcoat = clearcoat;
	material.clearcoatRoughness = clearcoatRoughness;
	material.clearcoatF0 = vec3( 0.04 );
	material.clearcoatF90 = 1.0;
	#ifdef USE_CLEARCOATMAP
		material.clearcoat *= texture2D( clearcoatMap, vClearcoatMapUv ).x;
	#endif
	#ifdef USE_CLEARCOAT_ROUGHNESSMAP
		material.clearcoatRoughness *= texture2D( clearcoatRoughnessMap, vClearcoatRoughnessMapUv ).y;
	#endif
	material.clearcoat = saturate( material.clearcoat );	material.clearcoatRoughness = max( material.clearcoatRoughness, 0.0525 );
	material.clearcoatRoughness += geometryRoughness;
	material.clearcoatRoughness = min( material.clearcoatRoughness, 1.0 );
#endif
#ifdef USE_DISPERSION
	material.dispersion = dispersion;
#endif
#ifdef USE_IRIDESCENCE
	material.iridescence = iridescence;
	material.iridescenceIOR = iridescenceIOR;
	#ifdef USE_IRIDESCENCEMAP
		material.iridescence *= texture2D( iridescenceMap, vIridescenceMapUv ).r;
	#endif
	#ifdef USE_IRIDESCENCE_THICKNESSMAP
		material.iridescenceThickness = (iridescenceThicknessMaximum - iridescenceThicknessMinimum) * texture2D( iridescenceThicknessMap, vIridescenceThicknessMapUv ).g + iridescenceThicknessMinimum;
	#else
		material.iridescenceThickness = iridescenceThicknessMaximum;
	#endif
#endif
#ifdef USE_SHEEN
	material.sheenColor = sheenColor;
	#ifdef USE_SHEEN_COLORMAP
		material.sheenColor *= texture2D( sheenColorMap, vSheenColorMapUv ).rgb;
	#endif
	material.sheenRoughness = clamp( sheenRoughness, 0.07, 1.0 );
	#ifdef USE_SHEEN_ROUGHNESSMAP
		material.sheenRoughness *= texture2D( sheenRoughnessMap, vSheenRoughnessMapUv ).a;
	#endif
#endif
#ifdef USE_ANISOTROPY
	#ifdef USE_ANISOTROPYMAP
		mat2 anisotropyMat = mat2( anisotropyVector.x, anisotropyVector.y, - anisotropyVector.y, anisotropyVector.x );
		vec3 anisotropyPolar = texture2D( anisotropyMap, vAnisotropyMapUv ).rgb;
		vec2 anisotropyV = anisotropyMat * normalize( 2.0 * anisotropyPolar.rg - vec2( 1.0 ) ) * anisotropyPolar.b;
	#else
		vec2 anisotropyV = anisotropyVector;
	#endif
	material.anisotropy = length( anisotropyV );
	if( material.anisotropy == 0.0 ) {
		anisotropyV = vec2( 1.0, 0.0 );
	} else {
		anisotropyV /= material.anisotropy;
		material.anisotropy = saturate( material.anisotropy );
	}
	material.alphaT = mix( pow2( material.roughness ), 1.0, pow2( material.anisotropy ) );
	material.anisotropyT = tbn[ 0 ] * anisotropyV.x + tbn[ 1 ] * anisotropyV.y;
	material.anisotropyB = tbn[ 1 ] * anisotropyV.x - tbn[ 0 ] * anisotropyV.y;
#endif`,Jx=`struct PhysicalMaterial {
	vec3 diffuseColor;
	float roughness;
	vec3 specularColor;
	float specularF90;
	float dispersion;
	#ifdef USE_CLEARCOAT
		float clearcoat;
		float clearcoatRoughness;
		vec3 clearcoatF0;
		float clearcoatF90;
	#endif
	#ifdef USE_IRIDESCENCE
		float iridescence;
		float iridescenceIOR;
		float iridescenceThickness;
		vec3 iridescenceFresnel;
		vec3 iridescenceF0;
	#endif
	#ifdef USE_SHEEN
		vec3 sheenColor;
		float sheenRoughness;
	#endif
	#ifdef IOR
		float ior;
	#endif
	#ifdef USE_TRANSMISSION
		float transmission;
		float transmissionAlpha;
		float thickness;
		float attenuationDistance;
		vec3 attenuationColor;
	#endif
	#ifdef USE_ANISOTROPY
		float anisotropy;
		float alphaT;
		vec3 anisotropyT;
		vec3 anisotropyB;
	#endif
};
vec3 clearcoatSpecularDirect = vec3( 0.0 );
vec3 clearcoatSpecularIndirect = vec3( 0.0 );
vec3 sheenSpecularDirect = vec3( 0.0 );
vec3 sheenSpecularIndirect = vec3(0.0 );
vec3 Schlick_to_F0( const in vec3 f, const in float f90, const in float dotVH ) {
    float x = clamp( 1.0 - dotVH, 0.0, 1.0 );
    float x2 = x * x;
    float x5 = clamp( x * x2 * x2, 0.0, 0.9999 );
    return ( f - vec3( f90 ) * x5 ) / ( 1.0 - x5 );
}
float V_GGX_SmithCorrelated( const in float alpha, const in float dotNL, const in float dotNV ) {
	float a2 = pow2( alpha );
	float gv = dotNL * sqrt( a2 + ( 1.0 - a2 ) * pow2( dotNV ) );
	float gl = dotNV * sqrt( a2 + ( 1.0 - a2 ) * pow2( dotNL ) );
	return 0.5 / max( gv + gl, EPSILON );
}
float D_GGX( const in float alpha, const in float dotNH ) {
	float a2 = pow2( alpha );
	float denom = pow2( dotNH ) * ( a2 - 1.0 ) + 1.0;
	return RECIPROCAL_PI * a2 / pow2( denom );
}
#ifdef USE_ANISOTROPY
	float V_GGX_SmithCorrelated_Anisotropic( const in float alphaT, const in float alphaB, const in float dotTV, const in float dotBV, const in float dotTL, const in float dotBL, const in float dotNV, const in float dotNL ) {
		float gv = dotNL * length( vec3( alphaT * dotTV, alphaB * dotBV, dotNV ) );
		float gl = dotNV * length( vec3( alphaT * dotTL, alphaB * dotBL, dotNL ) );
		float v = 0.5 / ( gv + gl );
		return saturate(v);
	}
	float D_GGX_Anisotropic( const in float alphaT, const in float alphaB, const in float dotNH, const in float dotTH, const in float dotBH ) {
		float a2 = alphaT * alphaB;
		highp vec3 v = vec3( alphaB * dotTH, alphaT * dotBH, a2 * dotNH );
		highp float v2 = dot( v, v );
		float w2 = a2 / v2;
		return RECIPROCAL_PI * a2 * pow2 ( w2 );
	}
#endif
#ifdef USE_CLEARCOAT
	vec3 BRDF_GGX_Clearcoat( const in vec3 lightDir, const in vec3 viewDir, const in vec3 normal, const in PhysicalMaterial material) {
		vec3 f0 = material.clearcoatF0;
		float f90 = material.clearcoatF90;
		float roughness = material.clearcoatRoughness;
		float alpha = pow2( roughness );
		vec3 halfDir = normalize( lightDir + viewDir );
		float dotNL = saturate( dot( normal, lightDir ) );
		float dotNV = saturate( dot( normal, viewDir ) );
		float dotNH = saturate( dot( normal, halfDir ) );
		float dotVH = saturate( dot( viewDir, halfDir ) );
		vec3 F = F_Schlick( f0, f90, dotVH );
		float V = V_GGX_SmithCorrelated( alpha, dotNL, dotNV );
		float D = D_GGX( alpha, dotNH );
		return F * ( V * D );
	}
#endif
vec3 BRDF_GGX( const in vec3 lightDir, const in vec3 viewDir, const in vec3 normal, const in PhysicalMaterial material ) {
	vec3 f0 = material.specularColor;
	float f90 = material.specularF90;
	float roughness = material.roughness;
	float alpha = pow2( roughness );
	vec3 halfDir = normalize( lightDir + viewDir );
	float dotNL = saturate( dot( normal, lightDir ) );
	float dotNV = saturate( dot( normal, viewDir ) );
	float dotNH = saturate( dot( normal, halfDir ) );
	float dotVH = saturate( dot( viewDir, halfDir ) );
	vec3 F = F_Schlick( f0, f90, dotVH );
	#ifdef USE_IRIDESCENCE
		F = mix( F, material.iridescenceFresnel, material.iridescence );
	#endif
	#ifdef USE_ANISOTROPY
		float dotTL = dot( material.anisotropyT, lightDir );
		float dotTV = dot( material.anisotropyT, viewDir );
		float dotTH = dot( material.anisotropyT, halfDir );
		float dotBL = dot( material.anisotropyB, lightDir );
		float dotBV = dot( material.anisotropyB, viewDir );
		float dotBH = dot( material.anisotropyB, halfDir );
		float V = V_GGX_SmithCorrelated_Anisotropic( material.alphaT, alpha, dotTV, dotBV, dotTL, dotBL, dotNV, dotNL );
		float D = D_GGX_Anisotropic( material.alphaT, alpha, dotNH, dotTH, dotBH );
	#else
		float V = V_GGX_SmithCorrelated( alpha, dotNL, dotNV );
		float D = D_GGX( alpha, dotNH );
	#endif
	return F * ( V * D );
}
vec2 LTC_Uv( const in vec3 N, const in vec3 V, const in float roughness ) {
	const float LUT_SIZE = 64.0;
	const float LUT_SCALE = ( LUT_SIZE - 1.0 ) / LUT_SIZE;
	const float LUT_BIAS = 0.5 / LUT_SIZE;
	float dotNV = saturate( dot( N, V ) );
	vec2 uv = vec2( roughness, sqrt( 1.0 - dotNV ) );
	uv = uv * LUT_SCALE + LUT_BIAS;
	return uv;
}
float LTC_ClippedSphereFormFactor( const in vec3 f ) {
	float l = length( f );
	return max( ( l * l + f.z ) / ( l + 1.0 ), 0.0 );
}
vec3 LTC_EdgeVectorFormFactor( const in vec3 v1, const in vec3 v2 ) {
	float x = dot( v1, v2 );
	float y = abs( x );
	float a = 0.8543985 + ( 0.4965155 + 0.0145206 * y ) * y;
	float b = 3.4175940 + ( 4.1616724 + y ) * y;
	float v = a / b;
	float theta_sintheta = ( x > 0.0 ) ? v : 0.5 * inversesqrt( max( 1.0 - x * x, 1e-7 ) ) - v;
	return cross( v1, v2 ) * theta_sintheta;
}
vec3 LTC_Evaluate( const in vec3 N, const in vec3 V, const in vec3 P, const in mat3 mInv, const in vec3 rectCoords[ 4 ] ) {
	vec3 v1 = rectCoords[ 1 ] - rectCoords[ 0 ];
	vec3 v2 = rectCoords[ 3 ] - rectCoords[ 0 ];
	vec3 lightNormal = cross( v1, v2 );
	if( dot( lightNormal, P - rectCoords[ 0 ] ) < 0.0 ) return vec3( 0.0 );
	vec3 T1, T2;
	T1 = normalize( V - N * dot( V, N ) );
	T2 = - cross( N, T1 );
	mat3 mat = mInv * transposeMat3( mat3( T1, T2, N ) );
	vec3 coords[ 4 ];
	coords[ 0 ] = mat * ( rectCoords[ 0 ] - P );
	coords[ 1 ] = mat * ( rectCoords[ 1 ] - P );
	coords[ 2 ] = mat * ( rectCoords[ 2 ] - P );
	coords[ 3 ] = mat * ( rectCoords[ 3 ] - P );
	coords[ 0 ] = normalize( coords[ 0 ] );
	coords[ 1 ] = normalize( coords[ 1 ] );
	coords[ 2 ] = normalize( coords[ 2 ] );
	coords[ 3 ] = normalize( coords[ 3 ] );
	vec3 vectorFormFactor = vec3( 0.0 );
	vectorFormFactor += LTC_EdgeVectorFormFactor( coords[ 0 ], coords[ 1 ] );
	vectorFormFactor += LTC_EdgeVectorFormFactor( coords[ 1 ], coords[ 2 ] );
	vectorFormFactor += LTC_EdgeVectorFormFactor( coords[ 2 ], coords[ 3 ] );
	vectorFormFactor += LTC_EdgeVectorFormFactor( coords[ 3 ], coords[ 0 ] );
	float result = LTC_ClippedSphereFormFactor( vectorFormFactor );
	return vec3( result );
}
#if defined( USE_SHEEN )
float D_Charlie( float roughness, float dotNH ) {
	float alpha = pow2( roughness );
	float invAlpha = 1.0 / alpha;
	float cos2h = dotNH * dotNH;
	float sin2h = max( 1.0 - cos2h, 0.0078125 );
	return ( 2.0 + invAlpha ) * pow( sin2h, invAlpha * 0.5 ) / ( 2.0 * PI );
}
float V_Neubelt( float dotNV, float dotNL ) {
	return saturate( 1.0 / ( 4.0 * ( dotNL + dotNV - dotNL * dotNV ) ) );
}
vec3 BRDF_Sheen( const in vec3 lightDir, const in vec3 viewDir, const in vec3 normal, vec3 sheenColor, const in float sheenRoughness ) {
	vec3 halfDir = normalize( lightDir + viewDir );
	float dotNL = saturate( dot( normal, lightDir ) );
	float dotNV = saturate( dot( normal, viewDir ) );
	float dotNH = saturate( dot( normal, halfDir ) );
	float D = D_Charlie( sheenRoughness, dotNH );
	float V = V_Neubelt( dotNV, dotNL );
	return sheenColor * ( D * V );
}
#endif
float IBLSheenBRDF( const in vec3 normal, const in vec3 viewDir, const in float roughness ) {
	float dotNV = saturate( dot( normal, viewDir ) );
	float r2 = roughness * roughness;
	float a = roughness < 0.25 ? -339.2 * r2 + 161.4 * roughness - 25.9 : -8.48 * r2 + 14.3 * roughness - 9.95;
	float b = roughness < 0.25 ? 44.0 * r2 - 23.7 * roughness + 3.26 : 1.97 * r2 - 3.27 * roughness + 0.72;
	float DG = exp( a * dotNV + b ) + ( roughness < 0.25 ? 0.0 : 0.1 * ( roughness - 0.25 ) );
	return saturate( DG * RECIPROCAL_PI );
}
vec2 DFGApprox( const in vec3 normal, const in vec3 viewDir, const in float roughness ) {
	float dotNV = saturate( dot( normal, viewDir ) );
	const vec4 c0 = vec4( - 1, - 0.0275, - 0.572, 0.022 );
	const vec4 c1 = vec4( 1, 0.0425, 1.04, - 0.04 );
	vec4 r = roughness * c0 + c1;
	float a004 = min( r.x * r.x, exp2( - 9.28 * dotNV ) ) * r.x + r.y;
	vec2 fab = vec2( - 1.04, 1.04 ) * a004 + r.zw;
	return fab;
}
vec3 EnvironmentBRDF( const in vec3 normal, const in vec3 viewDir, const in vec3 specularColor, const in float specularF90, const in float roughness ) {
	vec2 fab = DFGApprox( normal, viewDir, roughness );
	return specularColor * fab.x + specularF90 * fab.y;
}
#ifdef USE_IRIDESCENCE
void computeMultiscatteringIridescence( const in vec3 normal, const in vec3 viewDir, const in vec3 specularColor, const in float specularF90, const in float iridescence, const in vec3 iridescenceF0, const in float roughness, inout vec3 singleScatter, inout vec3 multiScatter ) {
#else
void computeMultiscattering( const in vec3 normal, const in vec3 viewDir, const in vec3 specularColor, const in float specularF90, const in float roughness, inout vec3 singleScatter, inout vec3 multiScatter ) {
#endif
	vec2 fab = DFGApprox( normal, viewDir, roughness );
	#ifdef USE_IRIDESCENCE
		vec3 Fr = mix( specularColor, iridescenceF0, iridescence );
	#else
		vec3 Fr = specularColor;
	#endif
	vec3 FssEss = Fr * fab.x + specularF90 * fab.y;
	float Ess = fab.x + fab.y;
	float Ems = 1.0 - Ess;
	vec3 Favg = Fr + ( 1.0 - Fr ) * 0.047619;	vec3 Fms = FssEss * Favg / ( 1.0 - Ems * Favg );
	singleScatter += FssEss;
	multiScatter += Fms * Ems;
}
#if NUM_RECT_AREA_LIGHTS > 0
	void RE_Direct_RectArea_Physical( const in RectAreaLight rectAreaLight, const in vec3 geometryPosition, const in vec3 geometryNormal, const in vec3 geometryViewDir, const in vec3 geometryClearcoatNormal, const in PhysicalMaterial material, inout ReflectedLight reflectedLight ) {
		vec3 normal = geometryNormal;
		vec3 viewDir = geometryViewDir;
		vec3 position = geometryPosition;
		vec3 lightPos = rectAreaLight.position;
		vec3 halfWidth = rectAreaLight.halfWidth;
		vec3 halfHeight = rectAreaLight.halfHeight;
		vec3 lightColor = rectAreaLight.color;
		float roughness = material.roughness;
		vec3 rectCoords[ 4 ];
		rectCoords[ 0 ] = lightPos + halfWidth - halfHeight;		rectCoords[ 1 ] = lightPos - halfWidth - halfHeight;
		rectCoords[ 2 ] = lightPos - halfWidth + halfHeight;
		rectCoords[ 3 ] = lightPos + halfWidth + halfHeight;
		vec2 uv = LTC_Uv( normal, viewDir, roughness );
		vec4 t1 = texture2D( ltc_1, uv );
		vec4 t2 = texture2D( ltc_2, uv );
		mat3 mInv = mat3(
			vec3( t1.x, 0, t1.y ),
			vec3(    0, 1,    0 ),
			vec3( t1.z, 0, t1.w )
		);
		vec3 fresnel = ( material.specularColor * t2.x + ( vec3( 1.0 ) - material.specularColor ) * t2.y );
		reflectedLight.directSpecular += lightColor * fresnel * LTC_Evaluate( normal, viewDir, position, mInv, rectCoords );
		reflectedLight.directDiffuse += lightColor * material.diffuseColor * LTC_Evaluate( normal, viewDir, position, mat3( 1.0 ), rectCoords );
	}
#endif
void RE_Direct_Physical( const in IncidentLight directLight, const in vec3 geometryPosition, const in vec3 geometryNormal, const in vec3 geometryViewDir, const in vec3 geometryClearcoatNormal, const in PhysicalMaterial material, inout ReflectedLight reflectedLight ) {
	float dotNL = saturate( dot( geometryNormal, directLight.direction ) );
	vec3 irradiance = dotNL * directLight.color;
	#ifdef USE_CLEARCOAT
		float dotNLcc = saturate( dot( geometryClearcoatNormal, directLight.direction ) );
		vec3 ccIrradiance = dotNLcc * directLight.color;
		clearcoatSpecularDirect += ccIrradiance * BRDF_GGX_Clearcoat( directLight.direction, geometryViewDir, geometryClearcoatNormal, material );
	#endif
	#ifdef USE_SHEEN
		sheenSpecularDirect += irradiance * BRDF_Sheen( directLight.direction, geometryViewDir, geometryNormal, material.sheenColor, material.sheenRoughness );
	#endif
	reflectedLight.directSpecular += irradiance * BRDF_GGX( directLight.direction, geometryViewDir, geometryNormal, material );
	reflectedLight.directDiffuse += irradiance * BRDF_Lambert( material.diffuseColor );
}
void RE_IndirectDiffuse_Physical( const in vec3 irradiance, const in vec3 geometryPosition, const in vec3 geometryNormal, const in vec3 geometryViewDir, const in vec3 geometryClearcoatNormal, const in PhysicalMaterial material, inout ReflectedLight reflectedLight ) {
	reflectedLight.indirectDiffuse += irradiance * BRDF_Lambert( material.diffuseColor );
}
void RE_IndirectSpecular_Physical( const in vec3 radiance, const in vec3 irradiance, const in vec3 clearcoatRadiance, const in vec3 geometryPosition, const in vec3 geometryNormal, const in vec3 geometryViewDir, const in vec3 geometryClearcoatNormal, const in PhysicalMaterial material, inout ReflectedLight reflectedLight) {
	#ifdef USE_CLEARCOAT
		clearcoatSpecularIndirect += clearcoatRadiance * EnvironmentBRDF( geometryClearcoatNormal, geometryViewDir, material.clearcoatF0, material.clearcoatF90, material.clearcoatRoughness );
	#endif
	#ifdef USE_SHEEN
		sheenSpecularIndirect += irradiance * material.sheenColor * IBLSheenBRDF( geometryNormal, geometryViewDir, material.sheenRoughness );
	#endif
	vec3 singleScattering = vec3( 0.0 );
	vec3 multiScattering = vec3( 0.0 );
	vec3 cosineWeightedIrradiance = irradiance * RECIPROCAL_PI;
	#ifdef USE_IRIDESCENCE
		computeMultiscatteringIridescence( geometryNormal, geometryViewDir, material.specularColor, material.specularF90, material.iridescence, material.iridescenceFresnel, material.roughness, singleScattering, multiScattering );
	#else
		computeMultiscattering( geometryNormal, geometryViewDir, material.specularColor, material.specularF90, material.roughness, singleScattering, multiScattering );
	#endif
	vec3 totalScattering = singleScattering + multiScattering;
	vec3 diffuse = material.diffuseColor * ( 1.0 - max( max( totalScattering.r, totalScattering.g ), totalScattering.b ) );
	reflectedLight.indirectSpecular += radiance * singleScattering;
	reflectedLight.indirectSpecular += multiScattering * cosineWeightedIrradiance;
	reflectedLight.indirectDiffuse += diffuse * cosineWeightedIrradiance;
}
#define RE_Direct				RE_Direct_Physical
#define RE_Direct_RectArea		RE_Direct_RectArea_Physical
#define RE_IndirectDiffuse		RE_IndirectDiffuse_Physical
#define RE_IndirectSpecular		RE_IndirectSpecular_Physical
float computeSpecularOcclusion( const in float dotNV, const in float ambientOcclusion, const in float roughness ) {
	return saturate( pow( dotNV + ambientOcclusion, exp2( - 16.0 * roughness - 1.0 ) ) - 1.0 + ambientOcclusion );
}`,Kx=`
vec3 geometryPosition = - vViewPosition;
vec3 geometryNormal = normal;
vec3 geometryViewDir = ( isOrthographic ) ? vec3( 0, 0, 1 ) : normalize( vViewPosition );
vec3 geometryClearcoatNormal = vec3( 0.0 );
#ifdef USE_CLEARCOAT
	geometryClearcoatNormal = clearcoatNormal;
#endif
#ifdef USE_IRIDESCENCE
	float dotNVi = saturate( dot( normal, geometryViewDir ) );
	if ( material.iridescenceThickness == 0.0 ) {
		material.iridescence = 0.0;
	} else {
		material.iridescence = saturate( material.iridescence );
	}
	if ( material.iridescence > 0.0 ) {
		material.iridescenceFresnel = evalIridescence( 1.0, material.iridescenceIOR, dotNVi, material.iridescenceThickness, material.specularColor );
		material.iridescenceF0 = Schlick_to_F0( material.iridescenceFresnel, 1.0, dotNVi );
	}
#endif
IncidentLight directLight;
#if ( NUM_POINT_LIGHTS > 0 ) && defined( RE_Direct )
	PointLight pointLight;
	#if defined( USE_SHADOWMAP ) && NUM_POINT_LIGHT_SHADOWS > 0
	PointLightShadow pointLightShadow;
	#endif
	#pragma unroll_loop_start
	for ( int i = 0; i < NUM_POINT_LIGHTS; i ++ ) {
		pointLight = pointLights[ i ];
		getPointLightInfo( pointLight, geometryPosition, directLight );
		#if defined( USE_SHADOWMAP ) && ( UNROLLED_LOOP_INDEX < NUM_POINT_LIGHT_SHADOWS )
		pointLightShadow = pointLightShadows[ i ];
		directLight.color *= ( directLight.visible && receiveShadow ) ? getPointShadow( pointShadowMap[ i ], pointLightShadow.shadowMapSize, pointLightShadow.shadowIntensity, pointLightShadow.shadowBias, pointLightShadow.shadowRadius, vPointShadowCoord[ i ], pointLightShadow.shadowCameraNear, pointLightShadow.shadowCameraFar ) : 1.0;
		#endif
		RE_Direct( directLight, geometryPosition, geometryNormal, geometryViewDir, geometryClearcoatNormal, material, reflectedLight );
	}
	#pragma unroll_loop_end
#endif
#if ( NUM_SPOT_LIGHTS > 0 ) && defined( RE_Direct )
	SpotLight spotLight;
	vec4 spotColor;
	vec3 spotLightCoord;
	bool inSpotLightMap;
	#if defined( USE_SHADOWMAP ) && NUM_SPOT_LIGHT_SHADOWS > 0
	SpotLightShadow spotLightShadow;
	#endif
	#pragma unroll_loop_start
	for ( int i = 0; i < NUM_SPOT_LIGHTS; i ++ ) {
		spotLight = spotLights[ i ];
		getSpotLightInfo( spotLight, geometryPosition, directLight );
		#if ( UNROLLED_LOOP_INDEX < NUM_SPOT_LIGHT_SHADOWS_WITH_MAPS )
		#define SPOT_LIGHT_MAP_INDEX UNROLLED_LOOP_INDEX
		#elif ( UNROLLED_LOOP_INDEX < NUM_SPOT_LIGHT_SHADOWS )
		#define SPOT_LIGHT_MAP_INDEX NUM_SPOT_LIGHT_MAPS
		#else
		#define SPOT_LIGHT_MAP_INDEX ( UNROLLED_LOOP_INDEX - NUM_SPOT_LIGHT_SHADOWS + NUM_SPOT_LIGHT_SHADOWS_WITH_MAPS )
		#endif
		#if ( SPOT_LIGHT_MAP_INDEX < NUM_SPOT_LIGHT_MAPS )
			spotLightCoord = vSpotLightCoord[ i ].xyz / vSpotLightCoord[ i ].w;
			inSpotLightMap = all( lessThan( abs( spotLightCoord * 2. - 1. ), vec3( 1.0 ) ) );
			spotColor = texture2D( spotLightMap[ SPOT_LIGHT_MAP_INDEX ], spotLightCoord.xy );
			directLight.color = inSpotLightMap ? directLight.color * spotColor.rgb : directLight.color;
		#endif
		#undef SPOT_LIGHT_MAP_INDEX
		#if defined( USE_SHADOWMAP ) && ( UNROLLED_LOOP_INDEX < NUM_SPOT_LIGHT_SHADOWS )
		spotLightShadow = spotLightShadows[ i ];
		directLight.color *= ( directLight.visible && receiveShadow ) ? getShadow( spotShadowMap[ i ], spotLightShadow.shadowMapSize, spotLightShadow.shadowIntensity, spotLightShadow.shadowBias, spotLightShadow.shadowRadius, vSpotLightCoord[ i ] ) : 1.0;
		#endif
		RE_Direct( directLight, geometryPosition, geometryNormal, geometryViewDir, geometryClearcoatNormal, material, reflectedLight );
	}
	#pragma unroll_loop_end
#endif
#if ( NUM_DIR_LIGHTS > 0 ) && defined( RE_Direct )
	DirectionalLight directionalLight;
	#if defined( USE_SHADOWMAP ) && NUM_DIR_LIGHT_SHADOWS > 0
	DirectionalLightShadow directionalLightShadow;
	#endif
	#pragma unroll_loop_start
	for ( int i = 0; i < NUM_DIR_LIGHTS; i ++ ) {
		directionalLight = directionalLights[ i ];
		getDirectionalLightInfo( directionalLight, directLight );
		#if defined( USE_SHADOWMAP ) && ( UNROLLED_LOOP_INDEX < NUM_DIR_LIGHT_SHADOWS )
		directionalLightShadow = directionalLightShadows[ i ];
		directLight.color *= ( directLight.visible && receiveShadow ) ? getShadow( directionalShadowMap[ i ], directionalLightShadow.shadowMapSize, directionalLightShadow.shadowIntensity, directionalLightShadow.shadowBias, directionalLightShadow.shadowRadius, vDirectionalShadowCoord[ i ] ) : 1.0;
		#endif
		RE_Direct( directLight, geometryPosition, geometryNormal, geometryViewDir, geometryClearcoatNormal, material, reflectedLight );
	}
	#pragma unroll_loop_end
#endif
#if ( NUM_RECT_AREA_LIGHTS > 0 ) && defined( RE_Direct_RectArea )
	RectAreaLight rectAreaLight;
	#pragma unroll_loop_start
	for ( int i = 0; i < NUM_RECT_AREA_LIGHTS; i ++ ) {
		rectAreaLight = rectAreaLights[ i ];
		RE_Direct_RectArea( rectAreaLight, geometryPosition, geometryNormal, geometryViewDir, geometryClearcoatNormal, material, reflectedLight );
	}
	#pragma unroll_loop_end
#endif
#if defined( RE_IndirectDiffuse )
	vec3 iblIrradiance = vec3( 0.0 );
	vec3 irradiance = getAmbientLightIrradiance( ambientLightColor );
	#if defined( USE_LIGHT_PROBES )
		irradiance += getLightProbeIrradiance( lightProbe, geometryNormal );
	#endif
	#if ( NUM_HEMI_LIGHTS > 0 )
		#pragma unroll_loop_start
		for ( int i = 0; i < NUM_HEMI_LIGHTS; i ++ ) {
			irradiance += getHemisphereLightIrradiance( hemisphereLights[ i ], geometryNormal );
		}
		#pragma unroll_loop_end
	#endif
#endif
#if defined( RE_IndirectSpecular )
	vec3 radiance = vec3( 0.0 );
	vec3 clearcoatRadiance = vec3( 0.0 );
#endif`,Qx=`#if defined( RE_IndirectDiffuse )
	#ifdef USE_LIGHTMAP
		vec4 lightMapTexel = texture2D( lightMap, vLightMapUv );
		vec3 lightMapIrradiance = lightMapTexel.rgb * lightMapIntensity;
		irradiance += lightMapIrradiance;
	#endif
	#if defined( USE_ENVMAP ) && defined( STANDARD ) && defined( ENVMAP_TYPE_CUBE_UV )
		iblIrradiance += getIBLIrradiance( geometryNormal );
	#endif
#endif
#if defined( USE_ENVMAP ) && defined( RE_IndirectSpecular )
	#ifdef USE_ANISOTROPY
		radiance += getIBLAnisotropyRadiance( geometryViewDir, geometryNormal, material.roughness, material.anisotropyB, material.anisotropy );
	#else
		radiance += getIBLRadiance( geometryViewDir, geometryNormal, material.roughness );
	#endif
	#ifdef USE_CLEARCOAT
		clearcoatRadiance += getIBLRadiance( geometryViewDir, geometryClearcoatNormal, material.clearcoatRoughness );
	#endif
#endif`,$x=`#if defined( RE_IndirectDiffuse )
	RE_IndirectDiffuse( irradiance, geometryPosition, geometryNormal, geometryViewDir, geometryClearcoatNormal, material, reflectedLight );
#endif
#if defined( RE_IndirectSpecular )
	RE_IndirectSpecular( radiance, iblIrradiance, clearcoatRadiance, geometryPosition, geometryNormal, geometryViewDir, geometryClearcoatNormal, material, reflectedLight );
#endif`,eM=`#if defined( USE_LOGARITHMIC_DEPTH_BUFFER )
	gl_FragDepth = vIsPerspective == 0.0 ? gl_FragCoord.z : log2( vFragDepth ) * logDepthBufFC * 0.5;
#endif`,tM=`#if defined( USE_LOGARITHMIC_DEPTH_BUFFER )
	uniform float logDepthBufFC;
	varying float vFragDepth;
	varying float vIsPerspective;
#endif`,nM=`#ifdef USE_LOGARITHMIC_DEPTH_BUFFER
	varying float vFragDepth;
	varying float vIsPerspective;
#endif`,iM=`#ifdef USE_LOGARITHMIC_DEPTH_BUFFER
	vFragDepth = 1.0 + gl_Position.w;
	vIsPerspective = float( isPerspectiveMatrix( projectionMatrix ) );
#endif`,rM=`#ifdef USE_MAP
	vec4 sampledDiffuseColor = texture2D( map, vMapUv );
	#ifdef DECODE_VIDEO_TEXTURE
		sampledDiffuseColor = sRGBTransferEOTF( sampledDiffuseColor );
	#endif
	diffuseColor *= sampledDiffuseColor;
#endif`,sM=`#ifdef USE_MAP
	uniform sampler2D map;
#endif`,aM=`#if defined( USE_MAP ) || defined( USE_ALPHAMAP )
	#if defined( USE_POINTS_UV )
		vec2 uv = vUv;
	#else
		vec2 uv = ( uvTransform * vec3( gl_PointCoord.x, 1.0 - gl_PointCoord.y, 1 ) ).xy;
	#endif
#endif
#ifdef USE_MAP
	diffuseColor *= texture2D( map, uv );
#endif
#ifdef USE_ALPHAMAP
	diffuseColor.a *= texture2D( alphaMap, uv ).g;
#endif`,oM=`#if defined( USE_POINTS_UV )
	varying vec2 vUv;
#else
	#if defined( USE_MAP ) || defined( USE_ALPHAMAP )
		uniform mat3 uvTransform;
	#endif
#endif
#ifdef USE_MAP
	uniform sampler2D map;
#endif
#ifdef USE_ALPHAMAP
	uniform sampler2D alphaMap;
#endif`,lM=`float metalnessFactor = metalness;
#ifdef USE_METALNESSMAP
	vec4 texelMetalness = texture2D( metalnessMap, vMetalnessMapUv );
	metalnessFactor *= texelMetalness.b;
#endif`,cM=`#ifdef USE_METALNESSMAP
	uniform sampler2D metalnessMap;
#endif`,uM=`#ifdef USE_INSTANCING_MORPH
	float morphTargetInfluences[ MORPHTARGETS_COUNT ];
	float morphTargetBaseInfluence = texelFetch( morphTexture, ivec2( 0, gl_InstanceID ), 0 ).r;
	for ( int i = 0; i < MORPHTARGETS_COUNT; i ++ ) {
		morphTargetInfluences[i] =  texelFetch( morphTexture, ivec2( i + 1, gl_InstanceID ), 0 ).r;
	}
#endif`,fM=`#if defined( USE_MORPHCOLORS )
	vColor *= morphTargetBaseInfluence;
	for ( int i = 0; i < MORPHTARGETS_COUNT; i ++ ) {
		#if defined( USE_COLOR_ALPHA )
			if ( morphTargetInfluences[ i ] != 0.0 ) vColor += getMorph( gl_VertexID, i, 2 ) * morphTargetInfluences[ i ];
		#elif defined( USE_COLOR )
			if ( morphTargetInfluences[ i ] != 0.0 ) vColor += getMorph( gl_VertexID, i, 2 ).rgb * morphTargetInfluences[ i ];
		#endif
	}
#endif`,hM=`#ifdef USE_MORPHNORMALS
	objectNormal *= morphTargetBaseInfluence;
	for ( int i = 0; i < MORPHTARGETS_COUNT; i ++ ) {
		if ( morphTargetInfluences[ i ] != 0.0 ) objectNormal += getMorph( gl_VertexID, i, 1 ).xyz * morphTargetInfluences[ i ];
	}
#endif`,dM=`#ifdef USE_MORPHTARGETS
	#ifndef USE_INSTANCING_MORPH
		uniform float morphTargetBaseInfluence;
		uniform float morphTargetInfluences[ MORPHTARGETS_COUNT ];
	#endif
	uniform sampler2DArray morphTargetsTexture;
	uniform ivec2 morphTargetsTextureSize;
	vec4 getMorph( const in int vertexIndex, const in int morphTargetIndex, const in int offset ) {
		int texelIndex = vertexIndex * MORPHTARGETS_TEXTURE_STRIDE + offset;
		int y = texelIndex / morphTargetsTextureSize.x;
		int x = texelIndex - y * morphTargetsTextureSize.x;
		ivec3 morphUV = ivec3( x, y, morphTargetIndex );
		return texelFetch( morphTargetsTexture, morphUV, 0 );
	}
#endif`,pM=`#ifdef USE_MORPHTARGETS
	transformed *= morphTargetBaseInfluence;
	for ( int i = 0; i < MORPHTARGETS_COUNT; i ++ ) {
		if ( morphTargetInfluences[ i ] != 0.0 ) transformed += getMorph( gl_VertexID, i, 0 ).xyz * morphTargetInfluences[ i ];
	}
#endif`,mM=`float faceDirection = gl_FrontFacing ? 1.0 : - 1.0;
#ifdef FLAT_SHADED
	vec3 fdx = dFdx( vViewPosition );
	vec3 fdy = dFdy( vViewPosition );
	vec3 normal = normalize( cross( fdx, fdy ) );
#else
	vec3 normal = normalize( vNormal );
	#ifdef DOUBLE_SIDED
		normal *= faceDirection;
	#endif
#endif
#if defined( USE_NORMALMAP_TANGENTSPACE ) || defined( USE_CLEARCOAT_NORMALMAP ) || defined( USE_ANISOTROPY )
	#ifdef USE_TANGENT
		mat3 tbn = mat3( normalize( vTangent ), normalize( vBitangent ), normal );
	#else
		mat3 tbn = getTangentFrame( - vViewPosition, normal,
		#if defined( USE_NORMALMAP )
			vNormalMapUv
		#elif defined( USE_CLEARCOAT_NORMALMAP )
			vClearcoatNormalMapUv
		#else
			vUv
		#endif
		);
	#endif
	#if defined( DOUBLE_SIDED ) && ! defined( FLAT_SHADED )
		tbn[0] *= faceDirection;
		tbn[1] *= faceDirection;
	#endif
#endif
#ifdef USE_CLEARCOAT_NORMALMAP
	#ifdef USE_TANGENT
		mat3 tbn2 = mat3( normalize( vTangent ), normalize( vBitangent ), normal );
	#else
		mat3 tbn2 = getTangentFrame( - vViewPosition, normal, vClearcoatNormalMapUv );
	#endif
	#if defined( DOUBLE_SIDED ) && ! defined( FLAT_SHADED )
		tbn2[0] *= faceDirection;
		tbn2[1] *= faceDirection;
	#endif
#endif
vec3 nonPerturbedNormal = normal;`,gM=`#ifdef USE_NORMALMAP_OBJECTSPACE
	normal = texture2D( normalMap, vNormalMapUv ).xyz * 2.0 - 1.0;
	#ifdef FLIP_SIDED
		normal = - normal;
	#endif
	#ifdef DOUBLE_SIDED
		normal = normal * faceDirection;
	#endif
	normal = normalize( normalMatrix * normal );
#elif defined( USE_NORMALMAP_TANGENTSPACE )
	vec3 mapN = texture2D( normalMap, vNormalMapUv ).xyz * 2.0 - 1.0;
	mapN.xy *= normalScale;
	normal = normalize( tbn * mapN );
#elif defined( USE_BUMPMAP )
	normal = perturbNormalArb( - vViewPosition, normal, dHdxy_fwd(), faceDirection );
#endif`,vM=`#ifndef FLAT_SHADED
	varying vec3 vNormal;
	#ifdef USE_TANGENT
		varying vec3 vTangent;
		varying vec3 vBitangent;
	#endif
#endif`,_M=`#ifndef FLAT_SHADED
	varying vec3 vNormal;
	#ifdef USE_TANGENT
		varying vec3 vTangent;
		varying vec3 vBitangent;
	#endif
#endif`,xM=`#ifndef FLAT_SHADED
	vNormal = normalize( transformedNormal );
	#ifdef USE_TANGENT
		vTangent = normalize( transformedTangent );
		vBitangent = normalize( cross( vNormal, vTangent ) * tangent.w );
	#endif
#endif`,MM=`#ifdef USE_NORMALMAP
	uniform sampler2D normalMap;
	uniform vec2 normalScale;
#endif
#ifdef USE_NORMALMAP_OBJECTSPACE
	uniform mat3 normalMatrix;
#endif
#if ! defined ( USE_TANGENT ) && ( defined ( USE_NORMALMAP_TANGENTSPACE ) || defined ( USE_CLEARCOAT_NORMALMAP ) || defined( USE_ANISOTROPY ) )
	mat3 getTangentFrame( vec3 eye_pos, vec3 surf_norm, vec2 uv ) {
		vec3 q0 = dFdx( eye_pos.xyz );
		vec3 q1 = dFdy( eye_pos.xyz );
		vec2 st0 = dFdx( uv.st );
		vec2 st1 = dFdy( uv.st );
		vec3 N = surf_norm;
		vec3 q1perp = cross( q1, N );
		vec3 q0perp = cross( N, q0 );
		vec3 T = q1perp * st0.x + q0perp * st1.x;
		vec3 B = q1perp * st0.y + q0perp * st1.y;
		float det = max( dot( T, T ), dot( B, B ) );
		float scale = ( det == 0.0 ) ? 0.0 : inversesqrt( det );
		return mat3( T * scale, B * scale, N );
	}
#endif`,SM=`#ifdef USE_CLEARCOAT
	vec3 clearcoatNormal = nonPerturbedNormal;
#endif`,EM=`#ifdef USE_CLEARCOAT_NORMALMAP
	vec3 clearcoatMapN = texture2D( clearcoatNormalMap, vClearcoatNormalMapUv ).xyz * 2.0 - 1.0;
	clearcoatMapN.xy *= clearcoatNormalScale;
	clearcoatNormal = normalize( tbn2 * clearcoatMapN );
#endif`,yM=`#ifdef USE_CLEARCOATMAP
	uniform sampler2D clearcoatMap;
#endif
#ifdef USE_CLEARCOAT_NORMALMAP
	uniform sampler2D clearcoatNormalMap;
	uniform vec2 clearcoatNormalScale;
#endif
#ifdef USE_CLEARCOAT_ROUGHNESSMAP
	uniform sampler2D clearcoatRoughnessMap;
#endif`,TM=`#ifdef USE_IRIDESCENCEMAP
	uniform sampler2D iridescenceMap;
#endif
#ifdef USE_IRIDESCENCE_THICKNESSMAP
	uniform sampler2D iridescenceThicknessMap;
#endif`,AM=`#ifdef OPAQUE
diffuseColor.a = 1.0;
#endif
#ifdef USE_TRANSMISSION
diffuseColor.a *= material.transmissionAlpha;
#endif
gl_FragColor = vec4( outgoingLight, diffuseColor.a );`,bM=`vec3 packNormalToRGB( const in vec3 normal ) {
	return normalize( normal ) * 0.5 + 0.5;
}
vec3 unpackRGBToNormal( const in vec3 rgb ) {
	return 2.0 * rgb.xyz - 1.0;
}
const float PackUpscale = 256. / 255.;const float UnpackDownscale = 255. / 256.;const float ShiftRight8 = 1. / 256.;
const float Inv255 = 1. / 255.;
const vec4 PackFactors = vec4( 1.0, 256.0, 256.0 * 256.0, 256.0 * 256.0 * 256.0 );
const vec2 UnpackFactors2 = vec2( UnpackDownscale, 1.0 / PackFactors.g );
const vec3 UnpackFactors3 = vec3( UnpackDownscale / PackFactors.rg, 1.0 / PackFactors.b );
const vec4 UnpackFactors4 = vec4( UnpackDownscale / PackFactors.rgb, 1.0 / PackFactors.a );
vec4 packDepthToRGBA( const in float v ) {
	if( v <= 0.0 )
		return vec4( 0., 0., 0., 0. );
	if( v >= 1.0 )
		return vec4( 1., 1., 1., 1. );
	float vuf;
	float af = modf( v * PackFactors.a, vuf );
	float bf = modf( vuf * ShiftRight8, vuf );
	float gf = modf( vuf * ShiftRight8, vuf );
	return vec4( vuf * Inv255, gf * PackUpscale, bf * PackUpscale, af );
}
vec3 packDepthToRGB( const in float v ) {
	if( v <= 0.0 )
		return vec3( 0., 0., 0. );
	if( v >= 1.0 )
		return vec3( 1., 1., 1. );
	float vuf;
	float bf = modf( v * PackFactors.b, vuf );
	float gf = modf( vuf * ShiftRight8, vuf );
	return vec3( vuf * Inv255, gf * PackUpscale, bf );
}
vec2 packDepthToRG( const in float v ) {
	if( v <= 0.0 )
		return vec2( 0., 0. );
	if( v >= 1.0 )
		return vec2( 1., 1. );
	float vuf;
	float gf = modf( v * 256., vuf );
	return vec2( vuf * Inv255, gf );
}
float unpackRGBAToDepth( const in vec4 v ) {
	return dot( v, UnpackFactors4 );
}
float unpackRGBToDepth( const in vec3 v ) {
	return dot( v, UnpackFactors3 );
}
float unpackRGToDepth( const in vec2 v ) {
	return v.r * UnpackFactors2.r + v.g * UnpackFactors2.g;
}
vec4 pack2HalfToRGBA( const in vec2 v ) {
	vec4 r = vec4( v.x, fract( v.x * 255.0 ), v.y, fract( v.y * 255.0 ) );
	return vec4( r.x - r.y / 255.0, r.y, r.z - r.w / 255.0, r.w );
}
vec2 unpackRGBATo2Half( const in vec4 v ) {
	return vec2( v.x + ( v.y / 255.0 ), v.z + ( v.w / 255.0 ) );
}
float viewZToOrthographicDepth( const in float viewZ, const in float near, const in float far ) {
	return ( viewZ + near ) / ( near - far );
}
float orthographicDepthToViewZ( const in float depth, const in float near, const in float far ) {
	return depth * ( near - far ) - near;
}
float viewZToPerspectiveDepth( const in float viewZ, const in float near, const in float far ) {
	return ( ( near + viewZ ) * far ) / ( ( far - near ) * viewZ );
}
float perspectiveDepthToViewZ( const in float depth, const in float near, const in float far ) {
	return ( near * far ) / ( ( far - near ) * depth - far );
}`,wM=`#ifdef PREMULTIPLIED_ALPHA
	gl_FragColor.rgb *= gl_FragColor.a;
#endif`,RM=`vec4 mvPosition = vec4( transformed, 1.0 );
#ifdef USE_BATCHING
	mvPosition = batchingMatrix * mvPosition;
#endif
#ifdef USE_INSTANCING
	mvPosition = instanceMatrix * mvPosition;
#endif
mvPosition = modelViewMatrix * mvPosition;
gl_Position = projectionMatrix * mvPosition;`,CM=`#ifdef DITHERING
	gl_FragColor.rgb = dithering( gl_FragColor.rgb );
#endif`,IM=`#ifdef DITHERING
	vec3 dithering( vec3 color ) {
		float grid_position = rand( gl_FragCoord.xy );
		vec3 dither_shift_RGB = vec3( 0.25 / 255.0, -0.25 / 255.0, 0.25 / 255.0 );
		dither_shift_RGB = mix( 2.0 * dither_shift_RGB, -2.0 * dither_shift_RGB, grid_position );
		return color + dither_shift_RGB;
	}
#endif`,PM=`float roughnessFactor = roughness;
#ifdef USE_ROUGHNESSMAP
	vec4 texelRoughness = texture2D( roughnessMap, vRoughnessMapUv );
	roughnessFactor *= texelRoughness.g;
#endif`,DM=`#ifdef USE_ROUGHNESSMAP
	uniform sampler2D roughnessMap;
#endif`,LM=`#if NUM_SPOT_LIGHT_COORDS > 0
	varying vec4 vSpotLightCoord[ NUM_SPOT_LIGHT_COORDS ];
#endif
#if NUM_SPOT_LIGHT_MAPS > 0
	uniform sampler2D spotLightMap[ NUM_SPOT_LIGHT_MAPS ];
#endif
#ifdef USE_SHADOWMAP
	#if NUM_DIR_LIGHT_SHADOWS > 0
		uniform sampler2D directionalShadowMap[ NUM_DIR_LIGHT_SHADOWS ];
		varying vec4 vDirectionalShadowCoord[ NUM_DIR_LIGHT_SHADOWS ];
		struct DirectionalLightShadow {
			float shadowIntensity;
			float shadowBias;
			float shadowNormalBias;
			float shadowRadius;
			vec2 shadowMapSize;
		};
		uniform DirectionalLightShadow directionalLightShadows[ NUM_DIR_LIGHT_SHADOWS ];
	#endif
	#if NUM_SPOT_LIGHT_SHADOWS > 0
		uniform sampler2D spotShadowMap[ NUM_SPOT_LIGHT_SHADOWS ];
		struct SpotLightShadow {
			float shadowIntensity;
			float shadowBias;
			float shadowNormalBias;
			float shadowRadius;
			vec2 shadowMapSize;
		};
		uniform SpotLightShadow spotLightShadows[ NUM_SPOT_LIGHT_SHADOWS ];
	#endif
	#if NUM_POINT_LIGHT_SHADOWS > 0
		uniform sampler2D pointShadowMap[ NUM_POINT_LIGHT_SHADOWS ];
		varying vec4 vPointShadowCoord[ NUM_POINT_LIGHT_SHADOWS ];
		struct PointLightShadow {
			float shadowIntensity;
			float shadowBias;
			float shadowNormalBias;
			float shadowRadius;
			vec2 shadowMapSize;
			float shadowCameraNear;
			float shadowCameraFar;
		};
		uniform PointLightShadow pointLightShadows[ NUM_POINT_LIGHT_SHADOWS ];
	#endif
	float texture2DCompare( sampler2D depths, vec2 uv, float compare ) {
		float depth = unpackRGBAToDepth( texture2D( depths, uv ) );
		#ifdef USE_REVERSED_DEPTH_BUFFER
			return step( depth, compare );
		#else
			return step( compare, depth );
		#endif
	}
	vec2 texture2DDistribution( sampler2D shadow, vec2 uv ) {
		return unpackRGBATo2Half( texture2D( shadow, uv ) );
	}
	float VSMShadow( sampler2D shadow, vec2 uv, float compare ) {
		float occlusion = 1.0;
		vec2 distribution = texture2DDistribution( shadow, uv );
		#ifdef USE_REVERSED_DEPTH_BUFFER
			float hard_shadow = step( distribution.x, compare );
		#else
			float hard_shadow = step( compare, distribution.x );
		#endif
		if ( hard_shadow != 1.0 ) {
			float distance = compare - distribution.x;
			float variance = max( 0.00000, distribution.y * distribution.y );
			float softness_probability = variance / (variance + distance * distance );			softness_probability = clamp( ( softness_probability - 0.3 ) / ( 0.95 - 0.3 ), 0.0, 1.0 );			occlusion = clamp( max( hard_shadow, softness_probability ), 0.0, 1.0 );
		}
		return occlusion;
	}
	float getShadow( sampler2D shadowMap, vec2 shadowMapSize, float shadowIntensity, float shadowBias, float shadowRadius, vec4 shadowCoord ) {
		float shadow = 1.0;
		shadowCoord.xyz /= shadowCoord.w;
		shadowCoord.z += shadowBias;
		bool inFrustum = shadowCoord.x >= 0.0 && shadowCoord.x <= 1.0 && shadowCoord.y >= 0.0 && shadowCoord.y <= 1.0;
		bool frustumTest = inFrustum && shadowCoord.z <= 1.0;
		if ( frustumTest ) {
		#if defined( SHADOWMAP_TYPE_PCF )
			vec2 texelSize = vec2( 1.0 ) / shadowMapSize;
			float dx0 = - texelSize.x * shadowRadius;
			float dy0 = - texelSize.y * shadowRadius;
			float dx1 = + texelSize.x * shadowRadius;
			float dy1 = + texelSize.y * shadowRadius;
			float dx2 = dx0 / 2.0;
			float dy2 = dy0 / 2.0;
			float dx3 = dx1 / 2.0;
			float dy3 = dy1 / 2.0;
			shadow = (
				texture2DCompare( shadowMap, shadowCoord.xy + vec2( dx0, dy0 ), shadowCoord.z ) +
				texture2DCompare( shadowMap, shadowCoord.xy + vec2( 0.0, dy0 ), shadowCoord.z ) +
				texture2DCompare( shadowMap, shadowCoord.xy + vec2( dx1, dy0 ), shadowCoord.z ) +
				texture2DCompare( shadowMap, shadowCoord.xy + vec2( dx2, dy2 ), shadowCoord.z ) +
				texture2DCompare( shadowMap, shadowCoord.xy + vec2( 0.0, dy2 ), shadowCoord.z ) +
				texture2DCompare( shadowMap, shadowCoord.xy + vec2( dx3, dy2 ), shadowCoord.z ) +
				texture2DCompare( shadowMap, shadowCoord.xy + vec2( dx0, 0.0 ), shadowCoord.z ) +
				texture2DCompare( shadowMap, shadowCoord.xy + vec2( dx2, 0.0 ), shadowCoord.z ) +
				texture2DCompare( shadowMap, shadowCoord.xy, shadowCoord.z ) +
				texture2DCompare( shadowMap, shadowCoord.xy + vec2( dx3, 0.0 ), shadowCoord.z ) +
				texture2DCompare( shadowMap, shadowCoord.xy + vec2( dx1, 0.0 ), shadowCoord.z ) +
				texture2DCompare( shadowMap, shadowCoord.xy + vec2( dx2, dy3 ), shadowCoord.z ) +
				texture2DCompare( shadowMap, shadowCoord.xy + vec2( 0.0, dy3 ), shadowCoord.z ) +
				texture2DCompare( shadowMap, shadowCoord.xy + vec2( dx3, dy3 ), shadowCoord.z ) +
				texture2DCompare( shadowMap, shadowCoord.xy + vec2( dx0, dy1 ), shadowCoord.z ) +
				texture2DCompare( shadowMap, shadowCoord.xy + vec2( 0.0, dy1 ), shadowCoord.z ) +
				texture2DCompare( shadowMap, shadowCoord.xy + vec2( dx1, dy1 ), shadowCoord.z )
			) * ( 1.0 / 17.0 );
		#elif defined( SHADOWMAP_TYPE_PCF_SOFT )
			vec2 texelSize = vec2( 1.0 ) / shadowMapSize;
			float dx = texelSize.x;
			float dy = texelSize.y;
			vec2 uv = shadowCoord.xy;
			vec2 f = fract( uv * shadowMapSize + 0.5 );
			uv -= f * texelSize;
			shadow = (
				texture2DCompare( shadowMap, uv, shadowCoord.z ) +
				texture2DCompare( shadowMap, uv + vec2( dx, 0.0 ), shadowCoord.z ) +
				texture2DCompare( shadowMap, uv + vec2( 0.0, dy ), shadowCoord.z ) +
				texture2DCompare( shadowMap, uv + texelSize, shadowCoord.z ) +
				mix( texture2DCompare( shadowMap, uv + vec2( -dx, 0.0 ), shadowCoord.z ),
					 texture2DCompare( shadowMap, uv + vec2( 2.0 * dx, 0.0 ), shadowCoord.z ),
					 f.x ) +
				mix( texture2DCompare( shadowMap, uv + vec2( -dx, dy ), shadowCoord.z ),
					 texture2DCompare( shadowMap, uv + vec2( 2.0 * dx, dy ), shadowCoord.z ),
					 f.x ) +
				mix( texture2DCompare( shadowMap, uv + vec2( 0.0, -dy ), shadowCoord.z ),
					 texture2DCompare( shadowMap, uv + vec2( 0.0, 2.0 * dy ), shadowCoord.z ),
					 f.y ) +
				mix( texture2DCompare( shadowMap, uv + vec2( dx, -dy ), shadowCoord.z ),
					 texture2DCompare( shadowMap, uv + vec2( dx, 2.0 * dy ), shadowCoord.z ),
					 f.y ) +
				mix( mix( texture2DCompare( shadowMap, uv + vec2( -dx, -dy ), shadowCoord.z ),
						  texture2DCompare( shadowMap, uv + vec2( 2.0 * dx, -dy ), shadowCoord.z ),
						  f.x ),
					 mix( texture2DCompare( shadowMap, uv + vec2( -dx, 2.0 * dy ), shadowCoord.z ),
						  texture2DCompare( shadowMap, uv + vec2( 2.0 * dx, 2.0 * dy ), shadowCoord.z ),
						  f.x ),
					 f.y )
			) * ( 1.0 / 9.0 );
		#elif defined( SHADOWMAP_TYPE_VSM )
			shadow = VSMShadow( shadowMap, shadowCoord.xy, shadowCoord.z );
		#else
			shadow = texture2DCompare( shadowMap, shadowCoord.xy, shadowCoord.z );
		#endif
		}
		return mix( 1.0, shadow, shadowIntensity );
	}
	vec2 cubeToUV( vec3 v, float texelSizeY ) {
		vec3 absV = abs( v );
		float scaleToCube = 1.0 / max( absV.x, max( absV.y, absV.z ) );
		absV *= scaleToCube;
		v *= scaleToCube * ( 1.0 - 2.0 * texelSizeY );
		vec2 planar = v.xy;
		float almostATexel = 1.5 * texelSizeY;
		float almostOne = 1.0 - almostATexel;
		if ( absV.z >= almostOne ) {
			if ( v.z > 0.0 )
				planar.x = 4.0 - v.x;
		} else if ( absV.x >= almostOne ) {
			float signX = sign( v.x );
			planar.x = v.z * signX + 2.0 * signX;
		} else if ( absV.y >= almostOne ) {
			float signY = sign( v.y );
			planar.x = v.x + 2.0 * signY + 2.0;
			planar.y = v.z * signY - 2.0;
		}
		return vec2( 0.125, 0.25 ) * planar + vec2( 0.375, 0.75 );
	}
	float getPointShadow( sampler2D shadowMap, vec2 shadowMapSize, float shadowIntensity, float shadowBias, float shadowRadius, vec4 shadowCoord, float shadowCameraNear, float shadowCameraFar ) {
		float shadow = 1.0;
		vec3 lightToPosition = shadowCoord.xyz;
		
		float lightToPositionLength = length( lightToPosition );
		if ( lightToPositionLength - shadowCameraFar <= 0.0 && lightToPositionLength - shadowCameraNear >= 0.0 ) {
			float dp = ( lightToPositionLength - shadowCameraNear ) / ( shadowCameraFar - shadowCameraNear );			dp += shadowBias;
			vec3 bd3D = normalize( lightToPosition );
			vec2 texelSize = vec2( 1.0 ) / ( shadowMapSize * vec2( 4.0, 2.0 ) );
			#if defined( SHADOWMAP_TYPE_PCF ) || defined( SHADOWMAP_TYPE_PCF_SOFT ) || defined( SHADOWMAP_TYPE_VSM )
				vec2 offset = vec2( - 1, 1 ) * shadowRadius * texelSize.y;
				shadow = (
					texture2DCompare( shadowMap, cubeToUV( bd3D + offset.xyy, texelSize.y ), dp ) +
					texture2DCompare( shadowMap, cubeToUV( bd3D + offset.yyy, texelSize.y ), dp ) +
					texture2DCompare( shadowMap, cubeToUV( bd3D + offset.xyx, texelSize.y ), dp ) +
					texture2DCompare( shadowMap, cubeToUV( bd3D + offset.yyx, texelSize.y ), dp ) +
					texture2DCompare( shadowMap, cubeToUV( bd3D, texelSize.y ), dp ) +
					texture2DCompare( shadowMap, cubeToUV( bd3D + offset.xxy, texelSize.y ), dp ) +
					texture2DCompare( shadowMap, cubeToUV( bd3D + offset.yxy, texelSize.y ), dp ) +
					texture2DCompare( shadowMap, cubeToUV( bd3D + offset.xxx, texelSize.y ), dp ) +
					texture2DCompare( shadowMap, cubeToUV( bd3D + offset.yxx, texelSize.y ), dp )
				) * ( 1.0 / 9.0 );
			#else
				shadow = texture2DCompare( shadowMap, cubeToUV( bd3D, texelSize.y ), dp );
			#endif
		}
		return mix( 1.0, shadow, shadowIntensity );
	}
#endif`,NM=`#if NUM_SPOT_LIGHT_COORDS > 0
	uniform mat4 spotLightMatrix[ NUM_SPOT_LIGHT_COORDS ];
	varying vec4 vSpotLightCoord[ NUM_SPOT_LIGHT_COORDS ];
#endif
#ifdef USE_SHADOWMAP
	#if NUM_DIR_LIGHT_SHADOWS > 0
		uniform mat4 directionalShadowMatrix[ NUM_DIR_LIGHT_SHADOWS ];
		varying vec4 vDirectionalShadowCoord[ NUM_DIR_LIGHT_SHADOWS ];
		struct DirectionalLightShadow {
			float shadowIntensity;
			float shadowBias;
			float shadowNormalBias;
			float shadowRadius;
			vec2 shadowMapSize;
		};
		uniform DirectionalLightShadow directionalLightShadows[ NUM_DIR_LIGHT_SHADOWS ];
	#endif
	#if NUM_SPOT_LIGHT_SHADOWS > 0
		struct SpotLightShadow {
			float shadowIntensity;
			float shadowBias;
			float shadowNormalBias;
			float shadowRadius;
			vec2 shadowMapSize;
		};
		uniform SpotLightShadow spotLightShadows[ NUM_SPOT_LIGHT_SHADOWS ];
	#endif
	#if NUM_POINT_LIGHT_SHADOWS > 0
		uniform mat4 pointShadowMatrix[ NUM_POINT_LIGHT_SHADOWS ];
		varying vec4 vPointShadowCoord[ NUM_POINT_LIGHT_SHADOWS ];
		struct PointLightShadow {
			float shadowIntensity;
			float shadowBias;
			float shadowNormalBias;
			float shadowRadius;
			vec2 shadowMapSize;
			float shadowCameraNear;
			float shadowCameraFar;
		};
		uniform PointLightShadow pointLightShadows[ NUM_POINT_LIGHT_SHADOWS ];
	#endif
#endif`,UM=`#if ( defined( USE_SHADOWMAP ) && ( NUM_DIR_LIGHT_SHADOWS > 0 || NUM_POINT_LIGHT_SHADOWS > 0 ) ) || ( NUM_SPOT_LIGHT_COORDS > 0 )
	vec3 shadowWorldNormal = inverseTransformDirection( transformedNormal, viewMatrix );
	vec4 shadowWorldPosition;
#endif
#if defined( USE_SHADOWMAP )
	#if NUM_DIR_LIGHT_SHADOWS > 0
		#pragma unroll_loop_start
		for ( int i = 0; i < NUM_DIR_LIGHT_SHADOWS; i ++ ) {
			shadowWorldPosition = worldPosition + vec4( shadowWorldNormal * directionalLightShadows[ i ].shadowNormalBias, 0 );
			vDirectionalShadowCoord[ i ] = directionalShadowMatrix[ i ] * shadowWorldPosition;
		}
		#pragma unroll_loop_end
	#endif
	#if NUM_POINT_LIGHT_SHADOWS > 0
		#pragma unroll_loop_start
		for ( int i = 0; i < NUM_POINT_LIGHT_SHADOWS; i ++ ) {
			shadowWorldPosition = worldPosition + vec4( shadowWorldNormal * pointLightShadows[ i ].shadowNormalBias, 0 );
			vPointShadowCoord[ i ] = pointShadowMatrix[ i ] * shadowWorldPosition;
		}
		#pragma unroll_loop_end
	#endif
#endif
#if NUM_SPOT_LIGHT_COORDS > 0
	#pragma unroll_loop_start
	for ( int i = 0; i < NUM_SPOT_LIGHT_COORDS; i ++ ) {
		shadowWorldPosition = worldPosition;
		#if ( defined( USE_SHADOWMAP ) && UNROLLED_LOOP_INDEX < NUM_SPOT_LIGHT_SHADOWS )
			shadowWorldPosition.xyz += shadowWorldNormal * spotLightShadows[ i ].shadowNormalBias;
		#endif
		vSpotLightCoord[ i ] = spotLightMatrix[ i ] * shadowWorldPosition;
	}
	#pragma unroll_loop_end
#endif`,OM=`float getShadowMask() {
	float shadow = 1.0;
	#ifdef USE_SHADOWMAP
	#if NUM_DIR_LIGHT_SHADOWS > 0
	DirectionalLightShadow directionalLight;
	#pragma unroll_loop_start
	for ( int i = 0; i < NUM_DIR_LIGHT_SHADOWS; i ++ ) {
		directionalLight = directionalLightShadows[ i ];
		shadow *= receiveShadow ? getShadow( directionalShadowMap[ i ], directionalLight.shadowMapSize, directionalLight.shadowIntensity, directionalLight.shadowBias, directionalLight.shadowRadius, vDirectionalShadowCoord[ i ] ) : 1.0;
	}
	#pragma unroll_loop_end
	#endif
	#if NUM_SPOT_LIGHT_SHADOWS > 0
	SpotLightShadow spotLight;
	#pragma unroll_loop_start
	for ( int i = 0; i < NUM_SPOT_LIGHT_SHADOWS; i ++ ) {
		spotLight = spotLightShadows[ i ];
		shadow *= receiveShadow ? getShadow( spotShadowMap[ i ], spotLight.shadowMapSize, spotLight.shadowIntensity, spotLight.shadowBias, spotLight.shadowRadius, vSpotLightCoord[ i ] ) : 1.0;
	}
	#pragma unroll_loop_end
	#endif
	#if NUM_POINT_LIGHT_SHADOWS > 0
	PointLightShadow pointLight;
	#pragma unroll_loop_start
	for ( int i = 0; i < NUM_POINT_LIGHT_SHADOWS; i ++ ) {
		pointLight = pointLightShadows[ i ];
		shadow *= receiveShadow ? getPointShadow( pointShadowMap[ i ], pointLight.shadowMapSize, pointLight.shadowIntensity, pointLight.shadowBias, pointLight.shadowRadius, vPointShadowCoord[ i ], pointLight.shadowCameraNear, pointLight.shadowCameraFar ) : 1.0;
	}
	#pragma unroll_loop_end
	#endif
	#endif
	return shadow;
}`,FM=`#ifdef USE_SKINNING
	mat4 boneMatX = getBoneMatrix( skinIndex.x );
	mat4 boneMatY = getBoneMatrix( skinIndex.y );
	mat4 boneMatZ = getBoneMatrix( skinIndex.z );
	mat4 boneMatW = getBoneMatrix( skinIndex.w );
#endif`,BM=`#ifdef USE_SKINNING
	uniform mat4 bindMatrix;
	uniform mat4 bindMatrixInverse;
	uniform highp sampler2D boneTexture;
	mat4 getBoneMatrix( const in float i ) {
		int size = textureSize( boneTexture, 0 ).x;
		int j = int( i ) * 4;
		int x = j % size;
		int y = j / size;
		vec4 v1 = texelFetch( boneTexture, ivec2( x, y ), 0 );
		vec4 v2 = texelFetch( boneTexture, ivec2( x + 1, y ), 0 );
		vec4 v3 = texelFetch( boneTexture, ivec2( x + 2, y ), 0 );
		vec4 v4 = texelFetch( boneTexture, ivec2( x + 3, y ), 0 );
		return mat4( v1, v2, v3, v4 );
	}
#endif`,kM=`#ifdef USE_SKINNING
	vec4 skinVertex = bindMatrix * vec4( transformed, 1.0 );
	vec4 skinned = vec4( 0.0 );
	skinned += boneMatX * skinVertex * skinWeight.x;
	skinned += boneMatY * skinVertex * skinWeight.y;
	skinned += boneMatZ * skinVertex * skinWeight.z;
	skinned += boneMatW * skinVertex * skinWeight.w;
	transformed = ( bindMatrixInverse * skinned ).xyz;
#endif`,zM=`#ifdef USE_SKINNING
	mat4 skinMatrix = mat4( 0.0 );
	skinMatrix += skinWeight.x * boneMatX;
	skinMatrix += skinWeight.y * boneMatY;
	skinMatrix += skinWeight.z * boneMatZ;
	skinMatrix += skinWeight.w * boneMatW;
	skinMatrix = bindMatrixInverse * skinMatrix * bindMatrix;
	objectNormal = vec4( skinMatrix * vec4( objectNormal, 0.0 ) ).xyz;
	#ifdef USE_TANGENT
		objectTangent = vec4( skinMatrix * vec4( objectTangent, 0.0 ) ).xyz;
	#endif
#endif`,HM=`float specularStrength;
#ifdef USE_SPECULARMAP
	vec4 texelSpecular = texture2D( specularMap, vSpecularMapUv );
	specularStrength = texelSpecular.r;
#else
	specularStrength = 1.0;
#endif`,GM=`#ifdef USE_SPECULARMAP
	uniform sampler2D specularMap;
#endif`,VM=`#if defined( TONE_MAPPING )
	gl_FragColor.rgb = toneMapping( gl_FragColor.rgb );
#endif`,WM=`#ifndef saturate
#define saturate( a ) clamp( a, 0.0, 1.0 )
#endif
uniform float toneMappingExposure;
vec3 LinearToneMapping( vec3 color ) {
	return saturate( toneMappingExposure * color );
}
vec3 ReinhardToneMapping( vec3 color ) {
	color *= toneMappingExposure;
	return saturate( color / ( vec3( 1.0 ) + color ) );
}
vec3 CineonToneMapping( vec3 color ) {
	color *= toneMappingExposure;
	color = max( vec3( 0.0 ), color - 0.004 );
	return pow( ( color * ( 6.2 * color + 0.5 ) ) / ( color * ( 6.2 * color + 1.7 ) + 0.06 ), vec3( 2.2 ) );
}
vec3 RRTAndODTFit( vec3 v ) {
	vec3 a = v * ( v + 0.0245786 ) - 0.000090537;
	vec3 b = v * ( 0.983729 * v + 0.4329510 ) + 0.238081;
	return a / b;
}
vec3 ACESFilmicToneMapping( vec3 color ) {
	const mat3 ACESInputMat = mat3(
		vec3( 0.59719, 0.07600, 0.02840 ),		vec3( 0.35458, 0.90834, 0.13383 ),
		vec3( 0.04823, 0.01566, 0.83777 )
	);
	const mat3 ACESOutputMat = mat3(
		vec3(  1.60475, -0.10208, -0.00327 ),		vec3( -0.53108,  1.10813, -0.07276 ),
		vec3( -0.07367, -0.00605,  1.07602 )
	);
	color *= toneMappingExposure / 0.6;
	color = ACESInputMat * color;
	color = RRTAndODTFit( color );
	color = ACESOutputMat * color;
	return saturate( color );
}
const mat3 LINEAR_REC2020_TO_LINEAR_SRGB = mat3(
	vec3( 1.6605, - 0.1246, - 0.0182 ),
	vec3( - 0.5876, 1.1329, - 0.1006 ),
	vec3( - 0.0728, - 0.0083, 1.1187 )
);
const mat3 LINEAR_SRGB_TO_LINEAR_REC2020 = mat3(
	vec3( 0.6274, 0.0691, 0.0164 ),
	vec3( 0.3293, 0.9195, 0.0880 ),
	vec3( 0.0433, 0.0113, 0.8956 )
);
vec3 agxDefaultContrastApprox( vec3 x ) {
	vec3 x2 = x * x;
	vec3 x4 = x2 * x2;
	return + 15.5 * x4 * x2
		- 40.14 * x4 * x
		+ 31.96 * x4
		- 6.868 * x2 * x
		+ 0.4298 * x2
		+ 0.1191 * x
		- 0.00232;
}
vec3 AgXToneMapping( vec3 color ) {
	const mat3 AgXInsetMatrix = mat3(
		vec3( 0.856627153315983, 0.137318972929847, 0.11189821299995 ),
		vec3( 0.0951212405381588, 0.761241990602591, 0.0767994186031903 ),
		vec3( 0.0482516061458583, 0.101439036467562, 0.811302368396859 )
	);
	const mat3 AgXOutsetMatrix = mat3(
		vec3( 1.1271005818144368, - 0.1413297634984383, - 0.14132976349843826 ),
		vec3( - 0.11060664309660323, 1.157823702216272, - 0.11060664309660294 ),
		vec3( - 0.016493938717834573, - 0.016493938717834257, 1.2519364065950405 )
	);
	const float AgxMinEv = - 12.47393;	const float AgxMaxEv = 4.026069;
	color *= toneMappingExposure;
	color = LINEAR_SRGB_TO_LINEAR_REC2020 * color;
	color = AgXInsetMatrix * color;
	color = max( color, 1e-10 );	color = log2( color );
	color = ( color - AgxMinEv ) / ( AgxMaxEv - AgxMinEv );
	color = clamp( color, 0.0, 1.0 );
	color = agxDefaultContrastApprox( color );
	color = AgXOutsetMatrix * color;
	color = pow( max( vec3( 0.0 ), color ), vec3( 2.2 ) );
	color = LINEAR_REC2020_TO_LINEAR_SRGB * color;
	color = clamp( color, 0.0, 1.0 );
	return color;
}
vec3 NeutralToneMapping( vec3 color ) {
	const float StartCompression = 0.8 - 0.04;
	const float Desaturation = 0.15;
	color *= toneMappingExposure;
	float x = min( color.r, min( color.g, color.b ) );
	float offset = x < 0.08 ? x - 6.25 * x * x : 0.04;
	color -= offset;
	float peak = max( color.r, max( color.g, color.b ) );
	if ( peak < StartCompression ) return color;
	float d = 1. - StartCompression;
	float newPeak = 1. - d * d / ( peak + d - StartCompression );
	color *= newPeak / peak;
	float g = 1. - 1. / ( Desaturation * ( peak - newPeak ) + 1. );
	return mix( color, vec3( newPeak ), g );
}
vec3 CustomToneMapping( vec3 color ) { return color; }`,XM=`#ifdef USE_TRANSMISSION
	material.transmission = transmission;
	material.transmissionAlpha = 1.0;
	material.thickness = thickness;
	material.attenuationDistance = attenuationDistance;
	material.attenuationColor = attenuationColor;
	#ifdef USE_TRANSMISSIONMAP
		material.transmission *= texture2D( transmissionMap, vTransmissionMapUv ).r;
	#endif
	#ifdef USE_THICKNESSMAP
		material.thickness *= texture2D( thicknessMap, vThicknessMapUv ).g;
	#endif
	vec3 pos = vWorldPosition;
	vec3 v = normalize( cameraPosition - pos );
	vec3 n = inverseTransformDirection( normal, viewMatrix );
	vec4 transmitted = getIBLVolumeRefraction(
		n, v, material.roughness, material.diffuseColor, material.specularColor, material.specularF90,
		pos, modelMatrix, viewMatrix, projectionMatrix, material.dispersion, material.ior, material.thickness,
		material.attenuationColor, material.attenuationDistance );
	material.transmissionAlpha = mix( material.transmissionAlpha, transmitted.a, material.transmission );
	totalDiffuse = mix( totalDiffuse, transmitted.rgb, material.transmission );
#endif`,YM=`#ifdef USE_TRANSMISSION
	uniform float transmission;
	uniform float thickness;
	uniform float attenuationDistance;
	uniform vec3 attenuationColor;
	#ifdef USE_TRANSMISSIONMAP
		uniform sampler2D transmissionMap;
	#endif
	#ifdef USE_THICKNESSMAP
		uniform sampler2D thicknessMap;
	#endif
	uniform vec2 transmissionSamplerSize;
	uniform sampler2D transmissionSamplerMap;
	uniform mat4 modelMatrix;
	uniform mat4 projectionMatrix;
	varying vec3 vWorldPosition;
	float w0( float a ) {
		return ( 1.0 / 6.0 ) * ( a * ( a * ( - a + 3.0 ) - 3.0 ) + 1.0 );
	}
	float w1( float a ) {
		return ( 1.0 / 6.0 ) * ( a *  a * ( 3.0 * a - 6.0 ) + 4.0 );
	}
	float w2( float a ){
		return ( 1.0 / 6.0 ) * ( a * ( a * ( - 3.0 * a + 3.0 ) + 3.0 ) + 1.0 );
	}
	float w3( float a ) {
		return ( 1.0 / 6.0 ) * ( a * a * a );
	}
	float g0( float a ) {
		return w0( a ) + w1( a );
	}
	float g1( float a ) {
		return w2( a ) + w3( a );
	}
	float h0( float a ) {
		return - 1.0 + w1( a ) / ( w0( a ) + w1( a ) );
	}
	float h1( float a ) {
		return 1.0 + w3( a ) / ( w2( a ) + w3( a ) );
	}
	vec4 bicubic( sampler2D tex, vec2 uv, vec4 texelSize, float lod ) {
		uv = uv * texelSize.zw + 0.5;
		vec2 iuv = floor( uv );
		vec2 fuv = fract( uv );
		float g0x = g0( fuv.x );
		float g1x = g1( fuv.x );
		float h0x = h0( fuv.x );
		float h1x = h1( fuv.x );
		float h0y = h0( fuv.y );
		float h1y = h1( fuv.y );
		vec2 p0 = ( vec2( iuv.x + h0x, iuv.y + h0y ) - 0.5 ) * texelSize.xy;
		vec2 p1 = ( vec2( iuv.x + h1x, iuv.y + h0y ) - 0.5 ) * texelSize.xy;
		vec2 p2 = ( vec2( iuv.x + h0x, iuv.y + h1y ) - 0.5 ) * texelSize.xy;
		vec2 p3 = ( vec2( iuv.x + h1x, iuv.y + h1y ) - 0.5 ) * texelSize.xy;
		return g0( fuv.y ) * ( g0x * textureLod( tex, p0, lod ) + g1x * textureLod( tex, p1, lod ) ) +
			g1( fuv.y ) * ( g0x * textureLod( tex, p2, lod ) + g1x * textureLod( tex, p3, lod ) );
	}
	vec4 textureBicubic( sampler2D sampler, vec2 uv, float lod ) {
		vec2 fLodSize = vec2( textureSize( sampler, int( lod ) ) );
		vec2 cLodSize = vec2( textureSize( sampler, int( lod + 1.0 ) ) );
		vec2 fLodSizeInv = 1.0 / fLodSize;
		vec2 cLodSizeInv = 1.0 / cLodSize;
		vec4 fSample = bicubic( sampler, uv, vec4( fLodSizeInv, fLodSize ), floor( lod ) );
		vec4 cSample = bicubic( sampler, uv, vec4( cLodSizeInv, cLodSize ), ceil( lod ) );
		return mix( fSample, cSample, fract( lod ) );
	}
	vec3 getVolumeTransmissionRay( const in vec3 n, const in vec3 v, const in float thickness, const in float ior, const in mat4 modelMatrix ) {
		vec3 refractionVector = refract( - v, normalize( n ), 1.0 / ior );
		vec3 modelScale;
		modelScale.x = length( vec3( modelMatrix[ 0 ].xyz ) );
		modelScale.y = length( vec3( modelMatrix[ 1 ].xyz ) );
		modelScale.z = length( vec3( modelMatrix[ 2 ].xyz ) );
		return normalize( refractionVector ) * thickness * modelScale;
	}
	float applyIorToRoughness( const in float roughness, const in float ior ) {
		return roughness * clamp( ior * 2.0 - 2.0, 0.0, 1.0 );
	}
	vec4 getTransmissionSample( const in vec2 fragCoord, const in float roughness, const in float ior ) {
		float lod = log2( transmissionSamplerSize.x ) * applyIorToRoughness( roughness, ior );
		return textureBicubic( transmissionSamplerMap, fragCoord.xy, lod );
	}
	vec3 volumeAttenuation( const in float transmissionDistance, const in vec3 attenuationColor, const in float attenuationDistance ) {
		if ( isinf( attenuationDistance ) ) {
			return vec3( 1.0 );
		} else {
			vec3 attenuationCoefficient = -log( attenuationColor ) / attenuationDistance;
			vec3 transmittance = exp( - attenuationCoefficient * transmissionDistance );			return transmittance;
		}
	}
	vec4 getIBLVolumeRefraction( const in vec3 n, const in vec3 v, const in float roughness, const in vec3 diffuseColor,
		const in vec3 specularColor, const in float specularF90, const in vec3 position, const in mat4 modelMatrix,
		const in mat4 viewMatrix, const in mat4 projMatrix, const in float dispersion, const in float ior, const in float thickness,
		const in vec3 attenuationColor, const in float attenuationDistance ) {
		vec4 transmittedLight;
		vec3 transmittance;
		#ifdef USE_DISPERSION
			float halfSpread = ( ior - 1.0 ) * 0.025 * dispersion;
			vec3 iors = vec3( ior - halfSpread, ior, ior + halfSpread );
			for ( int i = 0; i < 3; i ++ ) {
				vec3 transmissionRay = getVolumeTransmissionRay( n, v, thickness, iors[ i ], modelMatrix );
				vec3 refractedRayExit = position + transmissionRay;
				vec4 ndcPos = projMatrix * viewMatrix * vec4( refractedRayExit, 1.0 );
				vec2 refractionCoords = ndcPos.xy / ndcPos.w;
				refractionCoords += 1.0;
				refractionCoords /= 2.0;
				vec4 transmissionSample = getTransmissionSample( refractionCoords, roughness, iors[ i ] );
				transmittedLight[ i ] = transmissionSample[ i ];
				transmittedLight.a += transmissionSample.a;
				transmittance[ i ] = diffuseColor[ i ] * volumeAttenuation( length( transmissionRay ), attenuationColor, attenuationDistance )[ i ];
			}
			transmittedLight.a /= 3.0;
		#else
			vec3 transmissionRay = getVolumeTransmissionRay( n, v, thickness, ior, modelMatrix );
			vec3 refractedRayExit = position + transmissionRay;
			vec4 ndcPos = projMatrix * viewMatrix * vec4( refractedRayExit, 1.0 );
			vec2 refractionCoords = ndcPos.xy / ndcPos.w;
			refractionCoords += 1.0;
			refractionCoords /= 2.0;
			transmittedLight = getTransmissionSample( refractionCoords, roughness, ior );
			transmittance = diffuseColor * volumeAttenuation( length( transmissionRay ), attenuationColor, attenuationDistance );
		#endif
		vec3 attenuatedColor = transmittance * transmittedLight.rgb;
		vec3 F = EnvironmentBRDF( n, v, specularColor, specularF90, roughness );
		float transmittanceFactor = ( transmittance.r + transmittance.g + transmittance.b ) / 3.0;
		return vec4( ( 1.0 - F ) * attenuatedColor, 1.0 - ( 1.0 - transmittedLight.a ) * transmittanceFactor );
	}
#endif`,jM=`#if defined( USE_UV ) || defined( USE_ANISOTROPY )
	varying vec2 vUv;
#endif
#ifdef USE_MAP
	varying vec2 vMapUv;
#endif
#ifdef USE_ALPHAMAP
	varying vec2 vAlphaMapUv;
#endif
#ifdef USE_LIGHTMAP
	varying vec2 vLightMapUv;
#endif
#ifdef USE_AOMAP
	varying vec2 vAoMapUv;
#endif
#ifdef USE_BUMPMAP
	varying vec2 vBumpMapUv;
#endif
#ifdef USE_NORMALMAP
	varying vec2 vNormalMapUv;
#endif
#ifdef USE_EMISSIVEMAP
	varying vec2 vEmissiveMapUv;
#endif
#ifdef USE_METALNESSMAP
	varying vec2 vMetalnessMapUv;
#endif
#ifdef USE_ROUGHNESSMAP
	varying vec2 vRoughnessMapUv;
#endif
#ifdef USE_ANISOTROPYMAP
	varying vec2 vAnisotropyMapUv;
#endif
#ifdef USE_CLEARCOATMAP
	varying vec2 vClearcoatMapUv;
#endif
#ifdef USE_CLEARCOAT_NORMALMAP
	varying vec2 vClearcoatNormalMapUv;
#endif
#ifdef USE_CLEARCOAT_ROUGHNESSMAP
	varying vec2 vClearcoatRoughnessMapUv;
#endif
#ifdef USE_IRIDESCENCEMAP
	varying vec2 vIridescenceMapUv;
#endif
#ifdef USE_IRIDESCENCE_THICKNESSMAP
	varying vec2 vIridescenceThicknessMapUv;
#endif
#ifdef USE_SHEEN_COLORMAP
	varying vec2 vSheenColorMapUv;
#endif
#ifdef USE_SHEEN_ROUGHNESSMAP
	varying vec2 vSheenRoughnessMapUv;
#endif
#ifdef USE_SPECULARMAP
	varying vec2 vSpecularMapUv;
#endif
#ifdef USE_SPECULAR_COLORMAP
	varying vec2 vSpecularColorMapUv;
#endif
#ifdef USE_SPECULAR_INTENSITYMAP
	varying vec2 vSpecularIntensityMapUv;
#endif
#ifdef USE_TRANSMISSIONMAP
	uniform mat3 transmissionMapTransform;
	varying vec2 vTransmissionMapUv;
#endif
#ifdef USE_THICKNESSMAP
	uniform mat3 thicknessMapTransform;
	varying vec2 vThicknessMapUv;
#endif`,ZM=`#if defined( USE_UV ) || defined( USE_ANISOTROPY )
	varying vec2 vUv;
#endif
#ifdef USE_MAP
	uniform mat3 mapTransform;
	varying vec2 vMapUv;
#endif
#ifdef USE_ALPHAMAP
	uniform mat3 alphaMapTransform;
	varying vec2 vAlphaMapUv;
#endif
#ifdef USE_LIGHTMAP
	uniform mat3 lightMapTransform;
	varying vec2 vLightMapUv;
#endif
#ifdef USE_AOMAP
	uniform mat3 aoMapTransform;
	varying vec2 vAoMapUv;
#endif
#ifdef USE_BUMPMAP
	uniform mat3 bumpMapTransform;
	varying vec2 vBumpMapUv;
#endif
#ifdef USE_NORMALMAP
	uniform mat3 normalMapTransform;
	varying vec2 vNormalMapUv;
#endif
#ifdef USE_DISPLACEMENTMAP
	uniform mat3 displacementMapTransform;
	varying vec2 vDisplacementMapUv;
#endif
#ifdef USE_EMISSIVEMAP
	uniform mat3 emissiveMapTransform;
	varying vec2 vEmissiveMapUv;
#endif
#ifdef USE_METALNESSMAP
	uniform mat3 metalnessMapTransform;
	varying vec2 vMetalnessMapUv;
#endif
#ifdef USE_ROUGHNESSMAP
	uniform mat3 roughnessMapTransform;
	varying vec2 vRoughnessMapUv;
#endif
#ifdef USE_ANISOTROPYMAP
	uniform mat3 anisotropyMapTransform;
	varying vec2 vAnisotropyMapUv;
#endif
#ifdef USE_CLEARCOATMAP
	uniform mat3 clearcoatMapTransform;
	varying vec2 vClearcoatMapUv;
#endif
#ifdef USE_CLEARCOAT_NORMALMAP
	uniform mat3 clearcoatNormalMapTransform;
	varying vec2 vClearcoatNormalMapUv;
#endif
#ifdef USE_CLEARCOAT_ROUGHNESSMAP
	uniform mat3 clearcoatRoughnessMapTransform;
	varying vec2 vClearcoatRoughnessMapUv;
#endif
#ifdef USE_SHEEN_COLORMAP
	uniform mat3 sheenColorMapTransform;
	varying vec2 vSheenColorMapUv;
#endif
#ifdef USE_SHEEN_ROUGHNESSMAP
	uniform mat3 sheenRoughnessMapTransform;
	varying vec2 vSheenRoughnessMapUv;
#endif
#ifdef USE_IRIDESCENCEMAP
	uniform mat3 iridescenceMapTransform;
	varying vec2 vIridescenceMapUv;
#endif
#ifdef USE_IRIDESCENCE_THICKNESSMAP
	uniform mat3 iridescenceThicknessMapTransform;
	varying vec2 vIridescenceThicknessMapUv;
#endif
#ifdef USE_SPECULARMAP
	uniform mat3 specularMapTransform;
	varying vec2 vSpecularMapUv;
#endif
#ifdef USE_SPECULAR_COLORMAP
	uniform mat3 specularColorMapTransform;
	varying vec2 vSpecularColorMapUv;
#endif
#ifdef USE_SPECULAR_INTENSITYMAP
	uniform mat3 specularIntensityMapTransform;
	varying vec2 vSpecularIntensityMapUv;
#endif
#ifdef USE_TRANSMISSIONMAP
	uniform mat3 transmissionMapTransform;
	varying vec2 vTransmissionMapUv;
#endif
#ifdef USE_THICKNESSMAP
	uniform mat3 thicknessMapTransform;
	varying vec2 vThicknessMapUv;
#endif`,qM=`#if defined( USE_UV ) || defined( USE_ANISOTROPY )
	vUv = vec3( uv, 1 ).xy;
#endif
#ifdef USE_MAP
	vMapUv = ( mapTransform * vec3( MAP_UV, 1 ) ).xy;
#endif
#ifdef USE_ALPHAMAP
	vAlphaMapUv = ( alphaMapTransform * vec3( ALPHAMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_LIGHTMAP
	vLightMapUv = ( lightMapTransform * vec3( LIGHTMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_AOMAP
	vAoMapUv = ( aoMapTransform * vec3( AOMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_BUMPMAP
	vBumpMapUv = ( bumpMapTransform * vec3( BUMPMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_NORMALMAP
	vNormalMapUv = ( normalMapTransform * vec3( NORMALMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_DISPLACEMENTMAP
	vDisplacementMapUv = ( displacementMapTransform * vec3( DISPLACEMENTMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_EMISSIVEMAP
	vEmissiveMapUv = ( emissiveMapTransform * vec3( EMISSIVEMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_METALNESSMAP
	vMetalnessMapUv = ( metalnessMapTransform * vec3( METALNESSMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_ROUGHNESSMAP
	vRoughnessMapUv = ( roughnessMapTransform * vec3( ROUGHNESSMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_ANISOTROPYMAP
	vAnisotropyMapUv = ( anisotropyMapTransform * vec3( ANISOTROPYMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_CLEARCOATMAP
	vClearcoatMapUv = ( clearcoatMapTransform * vec3( CLEARCOATMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_CLEARCOAT_NORMALMAP
	vClearcoatNormalMapUv = ( clearcoatNormalMapTransform * vec3( CLEARCOAT_NORMALMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_CLEARCOAT_ROUGHNESSMAP
	vClearcoatRoughnessMapUv = ( clearcoatRoughnessMapTransform * vec3( CLEARCOAT_ROUGHNESSMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_IRIDESCENCEMAP
	vIridescenceMapUv = ( iridescenceMapTransform * vec3( IRIDESCENCEMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_IRIDESCENCE_THICKNESSMAP
	vIridescenceThicknessMapUv = ( iridescenceThicknessMapTransform * vec3( IRIDESCENCE_THICKNESSMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_SHEEN_COLORMAP
	vSheenColorMapUv = ( sheenColorMapTransform * vec3( SHEEN_COLORMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_SHEEN_ROUGHNESSMAP
	vSheenRoughnessMapUv = ( sheenRoughnessMapTransform * vec3( SHEEN_ROUGHNESSMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_SPECULARMAP
	vSpecularMapUv = ( specularMapTransform * vec3( SPECULARMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_SPECULAR_COLORMAP
	vSpecularColorMapUv = ( specularColorMapTransform * vec3( SPECULAR_COLORMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_SPECULAR_INTENSITYMAP
	vSpecularIntensityMapUv = ( specularIntensityMapTransform * vec3( SPECULAR_INTENSITYMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_TRANSMISSIONMAP
	vTransmissionMapUv = ( transmissionMapTransform * vec3( TRANSMISSIONMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_THICKNESSMAP
	vThicknessMapUv = ( thicknessMapTransform * vec3( THICKNESSMAP_UV, 1 ) ).xy;
#endif`,JM=`#if defined( USE_ENVMAP ) || defined( DISTANCE ) || defined ( USE_SHADOWMAP ) || defined ( USE_TRANSMISSION ) || NUM_SPOT_LIGHT_COORDS > 0
	vec4 worldPosition = vec4( transformed, 1.0 );
	#ifdef USE_BATCHING
		worldPosition = batchingMatrix * worldPosition;
	#endif
	#ifdef USE_INSTANCING
		worldPosition = instanceMatrix * worldPosition;
	#endif
	worldPosition = modelMatrix * worldPosition;
#endif`;const ke={alphahash_fragment:Q0,alphahash_pars_fragment:$0,alphamap_fragment:ex,alphamap_pars_fragment:tx,alphatest_fragment:nx,alphatest_pars_fragment:ix,aomap_fragment:rx,aomap_pars_fragment:sx,batching_pars_vertex:ax,batching_vertex:ox,begin_vertex:lx,beginnormal_vertex:cx,bsdfs:ux,iridescence_fragment:fx,bumpmap_pars_fragment:hx,clipping_planes_fragment:dx,clipping_planes_pars_fragment:px,clipping_planes_pars_vertex:mx,clipping_planes_vertex:gx,color_fragment:vx,color_pars_fragment:_x,color_pars_vertex:xx,color_vertex:Mx,common:Sx,cube_uv_reflection_fragment:Ex,defaultnormal_vertex:yx,displacementmap_pars_vertex:Tx,displacementmap_vertex:Ax,emissivemap_fragment:bx,emissivemap_pars_fragment:wx,colorspace_fragment:Rx,colorspace_pars_fragment:Cx,envmap_fragment:Ix,envmap_common_pars_fragment:Px,envmap_pars_fragment:Dx,envmap_pars_vertex:Lx,envmap_physical_pars_fragment:Wx,envmap_vertex:Nx,fog_vertex:Ux,fog_pars_vertex:Ox,fog_fragment:Fx,fog_pars_fragment:Bx,gradientmap_pars_fragment:kx,lightmap_pars_fragment:zx,lights_lambert_fragment:Hx,lights_lambert_pars_fragment:Gx,lights_pars_begin:Vx,lights_toon_fragment:Xx,lights_toon_pars_fragment:Yx,lights_phong_fragment:jx,lights_phong_pars_fragment:Zx,lights_physical_fragment:qx,lights_physical_pars_fragment:Jx,lights_fragment_begin:Kx,lights_fragment_maps:Qx,lights_fragment_end:$x,logdepthbuf_fragment:eM,logdepthbuf_pars_fragment:tM,logdepthbuf_pars_vertex:nM,logdepthbuf_vertex:iM,map_fragment:rM,map_pars_fragment:sM,map_particle_fragment:aM,map_particle_pars_fragment:oM,metalnessmap_fragment:lM,metalnessmap_pars_fragment:cM,morphinstance_vertex:uM,morphcolor_vertex:fM,morphnormal_vertex:hM,morphtarget_pars_vertex:dM,morphtarget_vertex:pM,normal_fragment_begin:mM,normal_fragment_maps:gM,normal_pars_fragment:vM,normal_pars_vertex:_M,normal_vertex:xM,normalmap_pars_fragment:MM,clearcoat_normal_fragment_begin:SM,clearcoat_normal_fragment_maps:EM,clearcoat_pars_fragment:yM,iridescence_pars_fragment:TM,opaque_fragment:AM,packing:bM,premultiplied_alpha_fragment:wM,project_vertex:RM,dithering_fragment:CM,dithering_pars_fragment:IM,roughnessmap_fragment:PM,roughnessmap_pars_fragment:DM,shadowmap_pars_fragment:LM,shadowmap_pars_vertex:NM,shadowmap_vertex:UM,shadowmask_pars_fragment:OM,skinbase_vertex:FM,skinning_pars_vertex:BM,skinning_vertex:kM,skinnormal_vertex:zM,specularmap_fragment:HM,specularmap_pars_fragment:GM,tonemapping_fragment:VM,tonemapping_pars_fragment:WM,transmission_fragment:XM,transmission_pars_fragment:YM,uv_pars_fragment:jM,uv_pars_vertex:ZM,uv_vertex:qM,worldpos_vertex:JM,background_vert:`varying vec2 vUv;
uniform mat3 uvTransform;
void main() {
	vUv = ( uvTransform * vec3( uv, 1 ) ).xy;
	gl_Position = vec4( position.xy, 1.0, 1.0 );
}`,background_frag:`uniform sampler2D t2D;
uniform float backgroundIntensity;
varying vec2 vUv;
void main() {
	vec4 texColor = texture2D( t2D, vUv );
	#ifdef DECODE_VIDEO_TEXTURE
		texColor = vec4( mix( pow( texColor.rgb * 0.9478672986 + vec3( 0.0521327014 ), vec3( 2.4 ) ), texColor.rgb * 0.0773993808, vec3( lessThanEqual( texColor.rgb, vec3( 0.04045 ) ) ) ), texColor.w );
	#endif
	texColor.rgb *= backgroundIntensity;
	gl_FragColor = texColor;
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
}`,backgroundCube_vert:`varying vec3 vWorldDirection;
#include <common>
void main() {
	vWorldDirection = transformDirection( position, modelMatrix );
	#include <begin_vertex>
	#include <project_vertex>
	gl_Position.z = gl_Position.w;
}`,backgroundCube_frag:`#ifdef ENVMAP_TYPE_CUBE
	uniform samplerCube envMap;
#elif defined( ENVMAP_TYPE_CUBE_UV )
	uniform sampler2D envMap;
#endif
uniform float flipEnvMap;
uniform float backgroundBlurriness;
uniform float backgroundIntensity;
uniform mat3 backgroundRotation;
varying vec3 vWorldDirection;
#include <cube_uv_reflection_fragment>
void main() {
	#ifdef ENVMAP_TYPE_CUBE
		vec4 texColor = textureCube( envMap, backgroundRotation * vec3( flipEnvMap * vWorldDirection.x, vWorldDirection.yz ) );
	#elif defined( ENVMAP_TYPE_CUBE_UV )
		vec4 texColor = textureCubeUV( envMap, backgroundRotation * vWorldDirection, backgroundBlurriness );
	#else
		vec4 texColor = vec4( 0.0, 0.0, 0.0, 1.0 );
	#endif
	texColor.rgb *= backgroundIntensity;
	gl_FragColor = texColor;
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
}`,cube_vert:`varying vec3 vWorldDirection;
#include <common>
void main() {
	vWorldDirection = transformDirection( position, modelMatrix );
	#include <begin_vertex>
	#include <project_vertex>
	gl_Position.z = gl_Position.w;
}`,cube_frag:`uniform samplerCube tCube;
uniform float tFlip;
uniform float opacity;
varying vec3 vWorldDirection;
void main() {
	vec4 texColor = textureCube( tCube, vec3( tFlip * vWorldDirection.x, vWorldDirection.yz ) );
	gl_FragColor = texColor;
	gl_FragColor.a *= opacity;
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
}`,depth_vert:`#include <common>
#include <batching_pars_vertex>
#include <uv_pars_vertex>
#include <displacementmap_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
varying vec2 vHighPrecisionZW;
void main() {
	#include <uv_vertex>
	#include <batching_vertex>
	#include <skinbase_vertex>
	#include <morphinstance_vertex>
	#ifdef USE_DISPLACEMENTMAP
		#include <beginnormal_vertex>
		#include <morphnormal_vertex>
		#include <skinnormal_vertex>
	#endif
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <displacementmap_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	vHighPrecisionZW = gl_Position.zw;
}`,depth_frag:`#if DEPTH_PACKING == 3200
	uniform float opacity;
#endif
#include <common>
#include <packing>
#include <uv_pars_fragment>
#include <map_pars_fragment>
#include <alphamap_pars_fragment>
#include <alphatest_pars_fragment>
#include <alphahash_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
varying vec2 vHighPrecisionZW;
void main() {
	vec4 diffuseColor = vec4( 1.0 );
	#include <clipping_planes_fragment>
	#if DEPTH_PACKING == 3200
		diffuseColor.a = opacity;
	#endif
	#include <map_fragment>
	#include <alphamap_fragment>
	#include <alphatest_fragment>
	#include <alphahash_fragment>
	#include <logdepthbuf_fragment>
	#ifdef USE_REVERSED_DEPTH_BUFFER
		float fragCoordZ = vHighPrecisionZW[ 0 ] / vHighPrecisionZW[ 1 ];
	#else
		float fragCoordZ = 0.5 * vHighPrecisionZW[ 0 ] / vHighPrecisionZW[ 1 ] + 0.5;
	#endif
	#if DEPTH_PACKING == 3200
		gl_FragColor = vec4( vec3( 1.0 - fragCoordZ ), opacity );
	#elif DEPTH_PACKING == 3201
		gl_FragColor = packDepthToRGBA( fragCoordZ );
	#elif DEPTH_PACKING == 3202
		gl_FragColor = vec4( packDepthToRGB( fragCoordZ ), 1.0 );
	#elif DEPTH_PACKING == 3203
		gl_FragColor = vec4( packDepthToRG( fragCoordZ ), 0.0, 1.0 );
	#endif
}`,distanceRGBA_vert:`#define DISTANCE
varying vec3 vWorldPosition;
#include <common>
#include <batching_pars_vertex>
#include <uv_pars_vertex>
#include <displacementmap_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	#include <uv_vertex>
	#include <batching_vertex>
	#include <skinbase_vertex>
	#include <morphinstance_vertex>
	#ifdef USE_DISPLACEMENTMAP
		#include <beginnormal_vertex>
		#include <morphnormal_vertex>
		#include <skinnormal_vertex>
	#endif
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <displacementmap_vertex>
	#include <project_vertex>
	#include <worldpos_vertex>
	#include <clipping_planes_vertex>
	vWorldPosition = worldPosition.xyz;
}`,distanceRGBA_frag:`#define DISTANCE
uniform vec3 referencePosition;
uniform float nearDistance;
uniform float farDistance;
varying vec3 vWorldPosition;
#include <common>
#include <packing>
#include <uv_pars_fragment>
#include <map_pars_fragment>
#include <alphamap_pars_fragment>
#include <alphatest_pars_fragment>
#include <alphahash_pars_fragment>
#include <clipping_planes_pars_fragment>
void main () {
	vec4 diffuseColor = vec4( 1.0 );
	#include <clipping_planes_fragment>
	#include <map_fragment>
	#include <alphamap_fragment>
	#include <alphatest_fragment>
	#include <alphahash_fragment>
	float dist = length( vWorldPosition - referencePosition );
	dist = ( dist - nearDistance ) / ( farDistance - nearDistance );
	dist = saturate( dist );
	gl_FragColor = packDepthToRGBA( dist );
}`,equirect_vert:`varying vec3 vWorldDirection;
#include <common>
void main() {
	vWorldDirection = transformDirection( position, modelMatrix );
	#include <begin_vertex>
	#include <project_vertex>
}`,equirect_frag:`uniform sampler2D tEquirect;
varying vec3 vWorldDirection;
#include <common>
void main() {
	vec3 direction = normalize( vWorldDirection );
	vec2 sampleUV = equirectUv( direction );
	gl_FragColor = texture2D( tEquirect, sampleUV );
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
}`,linedashed_vert:`uniform float scale;
attribute float lineDistance;
varying float vLineDistance;
#include <common>
#include <uv_pars_vertex>
#include <color_pars_vertex>
#include <fog_pars_vertex>
#include <morphtarget_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	vLineDistance = scale * lineDistance;
	#include <uv_vertex>
	#include <color_vertex>
	#include <morphinstance_vertex>
	#include <morphcolor_vertex>
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	#include <fog_vertex>
}`,linedashed_frag:`uniform vec3 diffuse;
uniform float opacity;
uniform float dashSize;
uniform float totalSize;
varying float vLineDistance;
#include <common>
#include <color_pars_fragment>
#include <uv_pars_fragment>
#include <map_pars_fragment>
#include <fog_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( diffuse, opacity );
	#include <clipping_planes_fragment>
	if ( mod( vLineDistance, totalSize ) > dashSize ) {
		discard;
	}
	vec3 outgoingLight = vec3( 0.0 );
	#include <logdepthbuf_fragment>
	#include <map_fragment>
	#include <color_fragment>
	outgoingLight = diffuseColor.rgb;
	#include <opaque_fragment>
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
	#include <fog_fragment>
	#include <premultiplied_alpha_fragment>
}`,meshbasic_vert:`#include <common>
#include <batching_pars_vertex>
#include <uv_pars_vertex>
#include <envmap_pars_vertex>
#include <color_pars_vertex>
#include <fog_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	#include <uv_vertex>
	#include <color_vertex>
	#include <morphinstance_vertex>
	#include <morphcolor_vertex>
	#include <batching_vertex>
	#if defined ( USE_ENVMAP ) || defined ( USE_SKINNING )
		#include <beginnormal_vertex>
		#include <morphnormal_vertex>
		#include <skinbase_vertex>
		#include <skinnormal_vertex>
		#include <defaultnormal_vertex>
	#endif
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	#include <worldpos_vertex>
	#include <envmap_vertex>
	#include <fog_vertex>
}`,meshbasic_frag:`uniform vec3 diffuse;
uniform float opacity;
#ifndef FLAT_SHADED
	varying vec3 vNormal;
#endif
#include <common>
#include <dithering_pars_fragment>
#include <color_pars_fragment>
#include <uv_pars_fragment>
#include <map_pars_fragment>
#include <alphamap_pars_fragment>
#include <alphatest_pars_fragment>
#include <alphahash_pars_fragment>
#include <aomap_pars_fragment>
#include <lightmap_pars_fragment>
#include <envmap_common_pars_fragment>
#include <envmap_pars_fragment>
#include <fog_pars_fragment>
#include <specularmap_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( diffuse, opacity );
	#include <clipping_planes_fragment>
	#include <logdepthbuf_fragment>
	#include <map_fragment>
	#include <color_fragment>
	#include <alphamap_fragment>
	#include <alphatest_fragment>
	#include <alphahash_fragment>
	#include <specularmap_fragment>
	ReflectedLight reflectedLight = ReflectedLight( vec3( 0.0 ), vec3( 0.0 ), vec3( 0.0 ), vec3( 0.0 ) );
	#ifdef USE_LIGHTMAP
		vec4 lightMapTexel = texture2D( lightMap, vLightMapUv );
		reflectedLight.indirectDiffuse += lightMapTexel.rgb * lightMapIntensity * RECIPROCAL_PI;
	#else
		reflectedLight.indirectDiffuse += vec3( 1.0 );
	#endif
	#include <aomap_fragment>
	reflectedLight.indirectDiffuse *= diffuseColor.rgb;
	vec3 outgoingLight = reflectedLight.indirectDiffuse;
	#include <envmap_fragment>
	#include <opaque_fragment>
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
	#include <fog_fragment>
	#include <premultiplied_alpha_fragment>
	#include <dithering_fragment>
}`,meshlambert_vert:`#define LAMBERT
varying vec3 vViewPosition;
#include <common>
#include <batching_pars_vertex>
#include <uv_pars_vertex>
#include <displacementmap_pars_vertex>
#include <envmap_pars_vertex>
#include <color_pars_vertex>
#include <fog_pars_vertex>
#include <normal_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <shadowmap_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	#include <uv_vertex>
	#include <color_vertex>
	#include <morphinstance_vertex>
	#include <morphcolor_vertex>
	#include <batching_vertex>
	#include <beginnormal_vertex>
	#include <morphnormal_vertex>
	#include <skinbase_vertex>
	#include <skinnormal_vertex>
	#include <defaultnormal_vertex>
	#include <normal_vertex>
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <displacementmap_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	vViewPosition = - mvPosition.xyz;
	#include <worldpos_vertex>
	#include <envmap_vertex>
	#include <shadowmap_vertex>
	#include <fog_vertex>
}`,meshlambert_frag:`#define LAMBERT
uniform vec3 diffuse;
uniform vec3 emissive;
uniform float opacity;
#include <common>
#include <packing>
#include <dithering_pars_fragment>
#include <color_pars_fragment>
#include <uv_pars_fragment>
#include <map_pars_fragment>
#include <alphamap_pars_fragment>
#include <alphatest_pars_fragment>
#include <alphahash_pars_fragment>
#include <aomap_pars_fragment>
#include <lightmap_pars_fragment>
#include <emissivemap_pars_fragment>
#include <envmap_common_pars_fragment>
#include <envmap_pars_fragment>
#include <fog_pars_fragment>
#include <bsdfs>
#include <lights_pars_begin>
#include <normal_pars_fragment>
#include <lights_lambert_pars_fragment>
#include <shadowmap_pars_fragment>
#include <bumpmap_pars_fragment>
#include <normalmap_pars_fragment>
#include <specularmap_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( diffuse, opacity );
	#include <clipping_planes_fragment>
	ReflectedLight reflectedLight = ReflectedLight( vec3( 0.0 ), vec3( 0.0 ), vec3( 0.0 ), vec3( 0.0 ) );
	vec3 totalEmissiveRadiance = emissive;
	#include <logdepthbuf_fragment>
	#include <map_fragment>
	#include <color_fragment>
	#include <alphamap_fragment>
	#include <alphatest_fragment>
	#include <alphahash_fragment>
	#include <specularmap_fragment>
	#include <normal_fragment_begin>
	#include <normal_fragment_maps>
	#include <emissivemap_fragment>
	#include <lights_lambert_fragment>
	#include <lights_fragment_begin>
	#include <lights_fragment_maps>
	#include <lights_fragment_end>
	#include <aomap_fragment>
	vec3 outgoingLight = reflectedLight.directDiffuse + reflectedLight.indirectDiffuse + totalEmissiveRadiance;
	#include <envmap_fragment>
	#include <opaque_fragment>
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
	#include <fog_fragment>
	#include <premultiplied_alpha_fragment>
	#include <dithering_fragment>
}`,meshmatcap_vert:`#define MATCAP
varying vec3 vViewPosition;
#include <common>
#include <batching_pars_vertex>
#include <uv_pars_vertex>
#include <color_pars_vertex>
#include <displacementmap_pars_vertex>
#include <fog_pars_vertex>
#include <normal_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	#include <uv_vertex>
	#include <color_vertex>
	#include <morphinstance_vertex>
	#include <morphcolor_vertex>
	#include <batching_vertex>
	#include <beginnormal_vertex>
	#include <morphnormal_vertex>
	#include <skinbase_vertex>
	#include <skinnormal_vertex>
	#include <defaultnormal_vertex>
	#include <normal_vertex>
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <displacementmap_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	#include <fog_vertex>
	vViewPosition = - mvPosition.xyz;
}`,meshmatcap_frag:`#define MATCAP
uniform vec3 diffuse;
uniform float opacity;
uniform sampler2D matcap;
varying vec3 vViewPosition;
#include <common>
#include <dithering_pars_fragment>
#include <color_pars_fragment>
#include <uv_pars_fragment>
#include <map_pars_fragment>
#include <alphamap_pars_fragment>
#include <alphatest_pars_fragment>
#include <alphahash_pars_fragment>
#include <fog_pars_fragment>
#include <normal_pars_fragment>
#include <bumpmap_pars_fragment>
#include <normalmap_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( diffuse, opacity );
	#include <clipping_planes_fragment>
	#include <logdepthbuf_fragment>
	#include <map_fragment>
	#include <color_fragment>
	#include <alphamap_fragment>
	#include <alphatest_fragment>
	#include <alphahash_fragment>
	#include <normal_fragment_begin>
	#include <normal_fragment_maps>
	vec3 viewDir = normalize( vViewPosition );
	vec3 x = normalize( vec3( viewDir.z, 0.0, - viewDir.x ) );
	vec3 y = cross( viewDir, x );
	vec2 uv = vec2( dot( x, normal ), dot( y, normal ) ) * 0.495 + 0.5;
	#ifdef USE_MATCAP
		vec4 matcapColor = texture2D( matcap, uv );
	#else
		vec4 matcapColor = vec4( vec3( mix( 0.2, 0.8, uv.y ) ), 1.0 );
	#endif
	vec3 outgoingLight = diffuseColor.rgb * matcapColor.rgb;
	#include <opaque_fragment>
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
	#include <fog_fragment>
	#include <premultiplied_alpha_fragment>
	#include <dithering_fragment>
}`,meshnormal_vert:`#define NORMAL
#if defined( FLAT_SHADED ) || defined( USE_BUMPMAP ) || defined( USE_NORMALMAP_TANGENTSPACE )
	varying vec3 vViewPosition;
#endif
#include <common>
#include <batching_pars_vertex>
#include <uv_pars_vertex>
#include <displacementmap_pars_vertex>
#include <normal_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	#include <uv_vertex>
	#include <batching_vertex>
	#include <beginnormal_vertex>
	#include <morphinstance_vertex>
	#include <morphnormal_vertex>
	#include <skinbase_vertex>
	#include <skinnormal_vertex>
	#include <defaultnormal_vertex>
	#include <normal_vertex>
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <displacementmap_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
#if defined( FLAT_SHADED ) || defined( USE_BUMPMAP ) || defined( USE_NORMALMAP_TANGENTSPACE )
	vViewPosition = - mvPosition.xyz;
#endif
}`,meshnormal_frag:`#define NORMAL
uniform float opacity;
#if defined( FLAT_SHADED ) || defined( USE_BUMPMAP ) || defined( USE_NORMALMAP_TANGENTSPACE )
	varying vec3 vViewPosition;
#endif
#include <packing>
#include <uv_pars_fragment>
#include <normal_pars_fragment>
#include <bumpmap_pars_fragment>
#include <normalmap_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( 0.0, 0.0, 0.0, opacity );
	#include <clipping_planes_fragment>
	#include <logdepthbuf_fragment>
	#include <normal_fragment_begin>
	#include <normal_fragment_maps>
	gl_FragColor = vec4( packNormalToRGB( normal ), diffuseColor.a );
	#ifdef OPAQUE
		gl_FragColor.a = 1.0;
	#endif
}`,meshphong_vert:`#define PHONG
varying vec3 vViewPosition;
#include <common>
#include <batching_pars_vertex>
#include <uv_pars_vertex>
#include <displacementmap_pars_vertex>
#include <envmap_pars_vertex>
#include <color_pars_vertex>
#include <fog_pars_vertex>
#include <normal_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <shadowmap_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	#include <uv_vertex>
	#include <color_vertex>
	#include <morphcolor_vertex>
	#include <batching_vertex>
	#include <beginnormal_vertex>
	#include <morphinstance_vertex>
	#include <morphnormal_vertex>
	#include <skinbase_vertex>
	#include <skinnormal_vertex>
	#include <defaultnormal_vertex>
	#include <normal_vertex>
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <displacementmap_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	vViewPosition = - mvPosition.xyz;
	#include <worldpos_vertex>
	#include <envmap_vertex>
	#include <shadowmap_vertex>
	#include <fog_vertex>
}`,meshphong_frag:`#define PHONG
uniform vec3 diffuse;
uniform vec3 emissive;
uniform vec3 specular;
uniform float shininess;
uniform float opacity;
#include <common>
#include <packing>
#include <dithering_pars_fragment>
#include <color_pars_fragment>
#include <uv_pars_fragment>
#include <map_pars_fragment>
#include <alphamap_pars_fragment>
#include <alphatest_pars_fragment>
#include <alphahash_pars_fragment>
#include <aomap_pars_fragment>
#include <lightmap_pars_fragment>
#include <emissivemap_pars_fragment>
#include <envmap_common_pars_fragment>
#include <envmap_pars_fragment>
#include <fog_pars_fragment>
#include <bsdfs>
#include <lights_pars_begin>
#include <normal_pars_fragment>
#include <lights_phong_pars_fragment>
#include <shadowmap_pars_fragment>
#include <bumpmap_pars_fragment>
#include <normalmap_pars_fragment>
#include <specularmap_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( diffuse, opacity );
	#include <clipping_planes_fragment>
	ReflectedLight reflectedLight = ReflectedLight( vec3( 0.0 ), vec3( 0.0 ), vec3( 0.0 ), vec3( 0.0 ) );
	vec3 totalEmissiveRadiance = emissive;
	#include <logdepthbuf_fragment>
	#include <map_fragment>
	#include <color_fragment>
	#include <alphamap_fragment>
	#include <alphatest_fragment>
	#include <alphahash_fragment>
	#include <specularmap_fragment>
	#include <normal_fragment_begin>
	#include <normal_fragment_maps>
	#include <emissivemap_fragment>
	#include <lights_phong_fragment>
	#include <lights_fragment_begin>
	#include <lights_fragment_maps>
	#include <lights_fragment_end>
	#include <aomap_fragment>
	vec3 outgoingLight = reflectedLight.directDiffuse + reflectedLight.indirectDiffuse + reflectedLight.directSpecular + reflectedLight.indirectSpecular + totalEmissiveRadiance;
	#include <envmap_fragment>
	#include <opaque_fragment>
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
	#include <fog_fragment>
	#include <premultiplied_alpha_fragment>
	#include <dithering_fragment>
}`,meshphysical_vert:`#define STANDARD
varying vec3 vViewPosition;
#ifdef USE_TRANSMISSION
	varying vec3 vWorldPosition;
#endif
#include <common>
#include <batching_pars_vertex>
#include <uv_pars_vertex>
#include <displacementmap_pars_vertex>
#include <color_pars_vertex>
#include <fog_pars_vertex>
#include <normal_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <shadowmap_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	#include <uv_vertex>
	#include <color_vertex>
	#include <morphinstance_vertex>
	#include <morphcolor_vertex>
	#include <batching_vertex>
	#include <beginnormal_vertex>
	#include <morphnormal_vertex>
	#include <skinbase_vertex>
	#include <skinnormal_vertex>
	#include <defaultnormal_vertex>
	#include <normal_vertex>
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <displacementmap_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	vViewPosition = - mvPosition.xyz;
	#include <worldpos_vertex>
	#include <shadowmap_vertex>
	#include <fog_vertex>
#ifdef USE_TRANSMISSION
	vWorldPosition = worldPosition.xyz;
#endif
}`,meshphysical_frag:`#define STANDARD
#ifdef PHYSICAL
	#define IOR
	#define USE_SPECULAR
#endif
uniform vec3 diffuse;
uniform vec3 emissive;
uniform float roughness;
uniform float metalness;
uniform float opacity;
#ifdef IOR
	uniform float ior;
#endif
#ifdef USE_SPECULAR
	uniform float specularIntensity;
	uniform vec3 specularColor;
	#ifdef USE_SPECULAR_COLORMAP
		uniform sampler2D specularColorMap;
	#endif
	#ifdef USE_SPECULAR_INTENSITYMAP
		uniform sampler2D specularIntensityMap;
	#endif
#endif
#ifdef USE_CLEARCOAT
	uniform float clearcoat;
	uniform float clearcoatRoughness;
#endif
#ifdef USE_DISPERSION
	uniform float dispersion;
#endif
#ifdef USE_IRIDESCENCE
	uniform float iridescence;
	uniform float iridescenceIOR;
	uniform float iridescenceThicknessMinimum;
	uniform float iridescenceThicknessMaximum;
#endif
#ifdef USE_SHEEN
	uniform vec3 sheenColor;
	uniform float sheenRoughness;
	#ifdef USE_SHEEN_COLORMAP
		uniform sampler2D sheenColorMap;
	#endif
	#ifdef USE_SHEEN_ROUGHNESSMAP
		uniform sampler2D sheenRoughnessMap;
	#endif
#endif
#ifdef USE_ANISOTROPY
	uniform vec2 anisotropyVector;
	#ifdef USE_ANISOTROPYMAP
		uniform sampler2D anisotropyMap;
	#endif
#endif
varying vec3 vViewPosition;
#include <common>
#include <packing>
#include <dithering_pars_fragment>
#include <color_pars_fragment>
#include <uv_pars_fragment>
#include <map_pars_fragment>
#include <alphamap_pars_fragment>
#include <alphatest_pars_fragment>
#include <alphahash_pars_fragment>
#include <aomap_pars_fragment>
#include <lightmap_pars_fragment>
#include <emissivemap_pars_fragment>
#include <iridescence_fragment>
#include <cube_uv_reflection_fragment>
#include <envmap_common_pars_fragment>
#include <envmap_physical_pars_fragment>
#include <fog_pars_fragment>
#include <lights_pars_begin>
#include <normal_pars_fragment>
#include <lights_physical_pars_fragment>
#include <transmission_pars_fragment>
#include <shadowmap_pars_fragment>
#include <bumpmap_pars_fragment>
#include <normalmap_pars_fragment>
#include <clearcoat_pars_fragment>
#include <iridescence_pars_fragment>
#include <roughnessmap_pars_fragment>
#include <metalnessmap_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( diffuse, opacity );
	#include <clipping_planes_fragment>
	ReflectedLight reflectedLight = ReflectedLight( vec3( 0.0 ), vec3( 0.0 ), vec3( 0.0 ), vec3( 0.0 ) );
	vec3 totalEmissiveRadiance = emissive;
	#include <logdepthbuf_fragment>
	#include <map_fragment>
	#include <color_fragment>
	#include <alphamap_fragment>
	#include <alphatest_fragment>
	#include <alphahash_fragment>
	#include <roughnessmap_fragment>
	#include <metalnessmap_fragment>
	#include <normal_fragment_begin>
	#include <normal_fragment_maps>
	#include <clearcoat_normal_fragment_begin>
	#include <clearcoat_normal_fragment_maps>
	#include <emissivemap_fragment>
	#include <lights_physical_fragment>
	#include <lights_fragment_begin>
	#include <lights_fragment_maps>
	#include <lights_fragment_end>
	#include <aomap_fragment>
	vec3 totalDiffuse = reflectedLight.directDiffuse + reflectedLight.indirectDiffuse;
	vec3 totalSpecular = reflectedLight.directSpecular + reflectedLight.indirectSpecular;
	#include <transmission_fragment>
	vec3 outgoingLight = totalDiffuse + totalSpecular + totalEmissiveRadiance;
	#ifdef USE_SHEEN
		float sheenEnergyComp = 1.0 - 0.157 * max3( material.sheenColor );
		outgoingLight = outgoingLight * sheenEnergyComp + sheenSpecularDirect + sheenSpecularIndirect;
	#endif
	#ifdef USE_CLEARCOAT
		float dotNVcc = saturate( dot( geometryClearcoatNormal, geometryViewDir ) );
		vec3 Fcc = F_Schlick( material.clearcoatF0, material.clearcoatF90, dotNVcc );
		outgoingLight = outgoingLight * ( 1.0 - material.clearcoat * Fcc ) + ( clearcoatSpecularDirect + clearcoatSpecularIndirect ) * material.clearcoat;
	#endif
	#include <opaque_fragment>
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
	#include <fog_fragment>
	#include <premultiplied_alpha_fragment>
	#include <dithering_fragment>
}`,meshtoon_vert:`#define TOON
varying vec3 vViewPosition;
#include <common>
#include <batching_pars_vertex>
#include <uv_pars_vertex>
#include <displacementmap_pars_vertex>
#include <color_pars_vertex>
#include <fog_pars_vertex>
#include <normal_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <shadowmap_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	#include <uv_vertex>
	#include <color_vertex>
	#include <morphinstance_vertex>
	#include <morphcolor_vertex>
	#include <batching_vertex>
	#include <beginnormal_vertex>
	#include <morphnormal_vertex>
	#include <skinbase_vertex>
	#include <skinnormal_vertex>
	#include <defaultnormal_vertex>
	#include <normal_vertex>
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <displacementmap_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	vViewPosition = - mvPosition.xyz;
	#include <worldpos_vertex>
	#include <shadowmap_vertex>
	#include <fog_vertex>
}`,meshtoon_frag:`#define TOON
uniform vec3 diffuse;
uniform vec3 emissive;
uniform float opacity;
#include <common>
#include <packing>
#include <dithering_pars_fragment>
#include <color_pars_fragment>
#include <uv_pars_fragment>
#include <map_pars_fragment>
#include <alphamap_pars_fragment>
#include <alphatest_pars_fragment>
#include <alphahash_pars_fragment>
#include <aomap_pars_fragment>
#include <lightmap_pars_fragment>
#include <emissivemap_pars_fragment>
#include <gradientmap_pars_fragment>
#include <fog_pars_fragment>
#include <bsdfs>
#include <lights_pars_begin>
#include <normal_pars_fragment>
#include <lights_toon_pars_fragment>
#include <shadowmap_pars_fragment>
#include <bumpmap_pars_fragment>
#include <normalmap_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( diffuse, opacity );
	#include <clipping_planes_fragment>
	ReflectedLight reflectedLight = ReflectedLight( vec3( 0.0 ), vec3( 0.0 ), vec3( 0.0 ), vec3( 0.0 ) );
	vec3 totalEmissiveRadiance = emissive;
	#include <logdepthbuf_fragment>
	#include <map_fragment>
	#include <color_fragment>
	#include <alphamap_fragment>
	#include <alphatest_fragment>
	#include <alphahash_fragment>
	#include <normal_fragment_begin>
	#include <normal_fragment_maps>
	#include <emissivemap_fragment>
	#include <lights_toon_fragment>
	#include <lights_fragment_begin>
	#include <lights_fragment_maps>
	#include <lights_fragment_end>
	#include <aomap_fragment>
	vec3 outgoingLight = reflectedLight.directDiffuse + reflectedLight.indirectDiffuse + totalEmissiveRadiance;
	#include <opaque_fragment>
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
	#include <fog_fragment>
	#include <premultiplied_alpha_fragment>
	#include <dithering_fragment>
}`,points_vert:`uniform float size;
uniform float scale;
#include <common>
#include <color_pars_vertex>
#include <fog_pars_vertex>
#include <morphtarget_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
#ifdef USE_POINTS_UV
	varying vec2 vUv;
	uniform mat3 uvTransform;
#endif
void main() {
	#ifdef USE_POINTS_UV
		vUv = ( uvTransform * vec3( uv, 1 ) ).xy;
	#endif
	#include <color_vertex>
	#include <morphinstance_vertex>
	#include <morphcolor_vertex>
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <project_vertex>
	gl_PointSize = size;
	#ifdef USE_SIZEATTENUATION
		bool isPerspective = isPerspectiveMatrix( projectionMatrix );
		if ( isPerspective ) gl_PointSize *= ( scale / - mvPosition.z );
	#endif
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	#include <worldpos_vertex>
	#include <fog_vertex>
}`,points_frag:`uniform vec3 diffuse;
uniform float opacity;
#include <common>
#include <color_pars_fragment>
#include <map_particle_pars_fragment>
#include <alphatest_pars_fragment>
#include <alphahash_pars_fragment>
#include <fog_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( diffuse, opacity );
	#include <clipping_planes_fragment>
	vec3 outgoingLight = vec3( 0.0 );
	#include <logdepthbuf_fragment>
	#include <map_particle_fragment>
	#include <color_fragment>
	#include <alphatest_fragment>
	#include <alphahash_fragment>
	outgoingLight = diffuseColor.rgb;
	#include <opaque_fragment>
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
	#include <fog_fragment>
	#include <premultiplied_alpha_fragment>
}`,shadow_vert:`#include <common>
#include <batching_pars_vertex>
#include <fog_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <shadowmap_pars_vertex>
void main() {
	#include <batching_vertex>
	#include <beginnormal_vertex>
	#include <morphinstance_vertex>
	#include <morphnormal_vertex>
	#include <skinbase_vertex>
	#include <skinnormal_vertex>
	#include <defaultnormal_vertex>
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <worldpos_vertex>
	#include <shadowmap_vertex>
	#include <fog_vertex>
}`,shadow_frag:`uniform vec3 color;
uniform float opacity;
#include <common>
#include <packing>
#include <fog_pars_fragment>
#include <bsdfs>
#include <lights_pars_begin>
#include <logdepthbuf_pars_fragment>
#include <shadowmap_pars_fragment>
#include <shadowmask_pars_fragment>
void main() {
	#include <logdepthbuf_fragment>
	gl_FragColor = vec4( color, opacity * ( 1.0 - getShadowMask() ) );
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
	#include <fog_fragment>
}`,sprite_vert:`uniform float rotation;
uniform vec2 center;
#include <common>
#include <uv_pars_vertex>
#include <fog_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	#include <uv_vertex>
	vec4 mvPosition = modelViewMatrix[ 3 ];
	vec2 scale = vec2( length( modelMatrix[ 0 ].xyz ), length( modelMatrix[ 1 ].xyz ) );
	#ifndef USE_SIZEATTENUATION
		bool isPerspective = isPerspectiveMatrix( projectionMatrix );
		if ( isPerspective ) scale *= - mvPosition.z;
	#endif
	vec2 alignedPosition = ( position.xy - ( center - vec2( 0.5 ) ) ) * scale;
	vec2 rotatedPosition;
	rotatedPosition.x = cos( rotation ) * alignedPosition.x - sin( rotation ) * alignedPosition.y;
	rotatedPosition.y = sin( rotation ) * alignedPosition.x + cos( rotation ) * alignedPosition.y;
	mvPosition.xy += rotatedPosition;
	gl_Position = projectionMatrix * mvPosition;
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	#include <fog_vertex>
}`,sprite_frag:`uniform vec3 diffuse;
uniform float opacity;
#include <common>
#include <uv_pars_fragment>
#include <map_pars_fragment>
#include <alphamap_pars_fragment>
#include <alphatest_pars_fragment>
#include <alphahash_pars_fragment>
#include <fog_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( diffuse, opacity );
	#include <clipping_planes_fragment>
	vec3 outgoingLight = vec3( 0.0 );
	#include <logdepthbuf_fragment>
	#include <map_fragment>
	#include <alphamap_fragment>
	#include <alphatest_fragment>
	#include <alphahash_fragment>
	outgoingLight = diffuseColor.rgb;
	#include <opaque_fragment>
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
	#include <fog_fragment>
}`},ce={common:{diffuse:{value:new Pe(16777215)},opacity:{value:1},map:{value:null},mapTransform:{value:new Fe},alphaMap:{value:null},alphaMapTransform:{value:new Fe},alphaTest:{value:0}},specularmap:{specularMap:{value:null},specularMapTransform:{value:new Fe}},envmap:{envMap:{value:null},envMapRotation:{value:new Fe},flipEnvMap:{value:-1},reflectivity:{value:1},ior:{value:1.5},refractionRatio:{value:.98}},aomap:{aoMap:{value:null},aoMapIntensity:{value:1},aoMapTransform:{value:new Fe}},lightmap:{lightMap:{value:null},lightMapIntensity:{value:1},lightMapTransform:{value:new Fe}},bumpmap:{bumpMap:{value:null},bumpMapTransform:{value:new Fe},bumpScale:{value:1}},normalmap:{normalMap:{value:null},normalMapTransform:{value:new Fe},normalScale:{value:new Xe(1,1)}},displacementmap:{displacementMap:{value:null},displacementMapTransform:{value:new Fe},displacementScale:{value:1},displacementBias:{value:0}},emissivemap:{emissiveMap:{value:null},emissiveMapTransform:{value:new Fe}},metalnessmap:{metalnessMap:{value:null},metalnessMapTransform:{value:new Fe}},roughnessmap:{roughnessMap:{value:null},roughnessMapTransform:{value:new Fe}},gradientmap:{gradientMap:{value:null}},fog:{fogDensity:{value:25e-5},fogNear:{value:1},fogFar:{value:2e3},fogColor:{value:new Pe(16777215)}},lights:{ambientLightColor:{value:[]},lightProbe:{value:[]},directionalLights:{value:[],properties:{direction:{},color:{}}},directionalLightShadows:{value:[],properties:{shadowIntensity:1,shadowBias:{},shadowNormalBias:{},shadowRadius:{},shadowMapSize:{}}},directionalShadowMap:{value:[]},directionalShadowMatrix:{value:[]},spotLights:{value:[],properties:{color:{},position:{},direction:{},distance:{},coneCos:{},penumbraCos:{},decay:{}}},spotLightShadows:{value:[],properties:{shadowIntensity:1,shadowBias:{},shadowNormalBias:{},shadowRadius:{},shadowMapSize:{}}},spotLightMap:{value:[]},spotShadowMap:{value:[]},spotLightMatrix:{value:[]},pointLights:{value:[],properties:{color:{},position:{},decay:{},distance:{}}},pointLightShadows:{value:[],properties:{shadowIntensity:1,shadowBias:{},shadowNormalBias:{},shadowRadius:{},shadowMapSize:{},shadowCameraNear:{},shadowCameraFar:{}}},pointShadowMap:{value:[]},pointShadowMatrix:{value:[]},hemisphereLights:{value:[],properties:{direction:{},skyColor:{},groundColor:{}}},rectAreaLights:{value:[],properties:{color:{},position:{},width:{},height:{}}},ltc_1:{value:null},ltc_2:{value:null}},points:{diffuse:{value:new Pe(16777215)},opacity:{value:1},size:{value:1},scale:{value:1},map:{value:null},alphaMap:{value:null},alphaMapTransform:{value:new Fe},alphaTest:{value:0},uvTransform:{value:new Fe}},sprite:{diffuse:{value:new Pe(16777215)},opacity:{value:1},center:{value:new Xe(.5,.5)},rotation:{value:0},map:{value:null},mapTransform:{value:new Fe},alphaMap:{value:null},alphaMapTransform:{value:new Fe},alphaTest:{value:0}}},ti={basic:{uniforms:Qt([ce.common,ce.specularmap,ce.envmap,ce.aomap,ce.lightmap,ce.fog]),vertexShader:ke.meshbasic_vert,fragmentShader:ke.meshbasic_frag},lambert:{uniforms:Qt([ce.common,ce.specularmap,ce.envmap,ce.aomap,ce.lightmap,ce.emissivemap,ce.bumpmap,ce.normalmap,ce.displacementmap,ce.fog,ce.lights,{emissive:{value:new Pe(0)}}]),vertexShader:ke.meshlambert_vert,fragmentShader:ke.meshlambert_frag},phong:{uniforms:Qt([ce.common,ce.specularmap,ce.envmap,ce.aomap,ce.lightmap,ce.emissivemap,ce.bumpmap,ce.normalmap,ce.displacementmap,ce.fog,ce.lights,{emissive:{value:new Pe(0)},specular:{value:new Pe(1118481)},shininess:{value:30}}]),vertexShader:ke.meshphong_vert,fragmentShader:ke.meshphong_frag},standard:{uniforms:Qt([ce.common,ce.envmap,ce.aomap,ce.lightmap,ce.emissivemap,ce.bumpmap,ce.normalmap,ce.displacementmap,ce.roughnessmap,ce.metalnessmap,ce.fog,ce.lights,{emissive:{value:new Pe(0)},roughness:{value:1},metalness:{value:0},envMapIntensity:{value:1}}]),vertexShader:ke.meshphysical_vert,fragmentShader:ke.meshphysical_frag},toon:{uniforms:Qt([ce.common,ce.aomap,ce.lightmap,ce.emissivemap,ce.bumpmap,ce.normalmap,ce.displacementmap,ce.gradientmap,ce.fog,ce.lights,{emissive:{value:new Pe(0)}}]),vertexShader:ke.meshtoon_vert,fragmentShader:ke.meshtoon_frag},matcap:{uniforms:Qt([ce.common,ce.bumpmap,ce.normalmap,ce.displacementmap,ce.fog,{matcap:{value:null}}]),vertexShader:ke.meshmatcap_vert,fragmentShader:ke.meshmatcap_frag},points:{uniforms:Qt([ce.points,ce.fog]),vertexShader:ke.points_vert,fragmentShader:ke.points_frag},dashed:{uniforms:Qt([ce.common,ce.fog,{scale:{value:1},dashSize:{value:1},totalSize:{value:2}}]),vertexShader:ke.linedashed_vert,fragmentShader:ke.linedashed_frag},depth:{uniforms:Qt([ce.common,ce.displacementmap]),vertexShader:ke.depth_vert,fragmentShader:ke.depth_frag},normal:{uniforms:Qt([ce.common,ce.bumpmap,ce.normalmap,ce.displacementmap,{opacity:{value:1}}]),vertexShader:ke.meshnormal_vert,fragmentShader:ke.meshnormal_frag},sprite:{uniforms:Qt([ce.sprite,ce.fog]),vertexShader:ke.sprite_vert,fragmentShader:ke.sprite_frag},background:{uniforms:{uvTransform:{value:new Fe},t2D:{value:null},backgroundIntensity:{value:1}},vertexShader:ke.background_vert,fragmentShader:ke.background_frag},backgroundCube:{uniforms:{envMap:{value:null},flipEnvMap:{value:-1},backgroundBlurriness:{value:0},backgroundIntensity:{value:1},backgroundRotation:{value:new Fe}},vertexShader:ke.backgroundCube_vert,fragmentShader:ke.backgroundCube_frag},cube:{uniforms:{tCube:{value:null},tFlip:{value:-1},opacity:{value:1}},vertexShader:ke.cube_vert,fragmentShader:ke.cube_frag},equirect:{uniforms:{tEquirect:{value:null}},vertexShader:ke.equirect_vert,fragmentShader:ke.equirect_frag},distanceRGBA:{uniforms:Qt([ce.common,ce.displacementmap,{referencePosition:{value:new N},nearDistance:{value:1},farDistance:{value:1e3}}]),vertexShader:ke.distanceRGBA_vert,fragmentShader:ke.distanceRGBA_frag},shadow:{uniforms:Qt([ce.lights,ce.fog,{color:{value:new Pe(0)},opacity:{value:1}}]),vertexShader:ke.shadow_vert,fragmentShader:ke.shadow_frag}};ti.physical={uniforms:Qt([ti.standard.uniforms,{clearcoat:{value:0},clearcoatMap:{value:null},clearcoatMapTransform:{value:new Fe},clearcoatNormalMap:{value:null},clearcoatNormalMapTransform:{value:new Fe},clearcoatNormalScale:{value:new Xe(1,1)},clearcoatRoughness:{value:0},clearcoatRoughnessMap:{value:null},clearcoatRoughnessMapTransform:{value:new Fe},dispersion:{value:0},iridescence:{value:0},iridescenceMap:{value:null},iridescenceMapTransform:{value:new Fe},iridescenceIOR:{value:1.3},iridescenceThicknessMinimum:{value:100},iridescenceThicknessMaximum:{value:400},iridescenceThicknessMap:{value:null},iridescenceThicknessMapTransform:{value:new Fe},sheen:{value:0},sheenColor:{value:new Pe(0)},sheenColorMap:{value:null},sheenColorMapTransform:{value:new Fe},sheenRoughness:{value:1},sheenRoughnessMap:{value:null},sheenRoughnessMapTransform:{value:new Fe},transmission:{value:0},transmissionMap:{value:null},transmissionMapTransform:{value:new Fe},transmissionSamplerSize:{value:new Xe},transmissionSamplerMap:{value:null},thickness:{value:0},thicknessMap:{value:null},thicknessMapTransform:{value:new Fe},attenuationDistance:{value:0},attenuationColor:{value:new Pe(0)},specularColor:{value:new Pe(1,1,1)},specularColorMap:{value:null},specularColorMapTransform:{value:new Fe},specularIntensity:{value:1},specularIntensityMap:{value:null},specularIntensityMapTransform:{value:new Fe},anisotropyVector:{value:new Xe},anisotropyMap:{value:null},anisotropyMapTransform:{value:new Fe}}]),vertexShader:ke.meshphysical_vert,fragmentShader:ke.meshphysical_frag};const Do={r:0,b:0,g:0},gr=new Qn,KM=new Be;function QM(i,e,t,n,r,s,a){const o=new Pe(0);let c=s===!0?0:1,l,u,f=null,h=0,d=null;function g(S){let x=S.isScene===!0?S.background:null;return x&&x.isTexture&&(x=(S.backgroundBlurriness>0?t:e).get(x)),x}function v(S){let x=!1;const w=g(S);w===null?p(o,c):w&&w.isColor&&(p(w,1),x=!0);const A=i.xr.getEnvironmentBlendMode();A==="additive"?n.buffers.color.setClear(0,0,0,1,a):A==="alpha-blend"&&n.buffers.color.setClear(0,0,0,0,a),(i.autoClear||x)&&(n.buffers.depth.setTest(!0),n.buffers.depth.setMask(!0),n.buffers.color.setMask(!0),i.clear(i.autoClearColor,i.autoClearDepth,i.autoClearStencil))}function m(S,x){const w=g(x);w&&(w.isCubeTexture||w.mapping===Ya)?(u===void 0&&(u=new sn(new ra(1,1,1),new Wi({name:"BackgroundCubeMaterial",uniforms:ns(ti.backgroundCube.uniforms),vertexShader:ti.backgroundCube.vertexShader,fragmentShader:ti.backgroundCube.fragmentShader,side:rn,depthTest:!1,depthWrite:!1,fog:!1,allowOverride:!1})),u.geometry.deleteAttribute("normal"),u.geometry.deleteAttribute("uv"),u.onBeforeRender=function(A,R,L){this.matrixWorld.copyPosition(L.matrixWorld)},Object.defineProperty(u.material,"envMap",{get:function(){return this.uniforms.envMap.value}}),r.update(u)),gr.copy(x.backgroundRotation),gr.x*=-1,gr.y*=-1,gr.z*=-1,w.isCubeTexture&&w.isRenderTargetTexture===!1&&(gr.y*=-1,gr.z*=-1),u.material.uniforms.envMap.value=w,u.material.uniforms.flipEnvMap.value=w.isCubeTexture&&w.isRenderTargetTexture===!1?-1:1,u.material.uniforms.backgroundBlurriness.value=x.backgroundBlurriness,u.material.uniforms.backgroundIntensity.value=x.backgroundIntensity,u.material.uniforms.backgroundRotation.value.setFromMatrix4(KM.makeRotationFromEuler(gr)),u.material.toneMapped=Ze.getTransfer(w.colorSpace)!==rt,(f!==w||h!==w.version||d!==i.toneMapping)&&(u.material.needsUpdate=!0,f=w,h=w.version,d=i.toneMapping),u.layers.enableAll(),S.unshift(u,u.geometry,u.material,0,0,null)):w&&w.isTexture&&(l===void 0&&(l=new sn(new la(2,2),new Wi({name:"BackgroundMaterial",uniforms:ns(ti.background.uniforms),vertexShader:ti.background.vertexShader,fragmentShader:ti.background.fragmentShader,side:di,depthTest:!1,depthWrite:!1,fog:!1,allowOverride:!1})),l.geometry.deleteAttribute("normal"),Object.defineProperty(l.material,"map",{get:function(){return this.uniforms.t2D.value}}),r.update(l)),l.material.uniforms.t2D.value=w,l.material.uniforms.backgroundIntensity.value=x.backgroundIntensity,l.material.toneMapped=Ze.getTransfer(w.colorSpace)!==rt,w.matrixAutoUpdate===!0&&w.updateMatrix(),l.material.uniforms.uvTransform.value.copy(w.matrix),(f!==w||h!==w.version||d!==i.toneMapping)&&(l.material.needsUpdate=!0,f=w,h=w.version,d=i.toneMapping),l.layers.enableAll(),S.unshift(l,l.geometry,l.material,0,0,null))}function p(S,x){S.getRGB(Do,fd(i)),n.buffers.color.setClear(Do.r,Do.g,Do.b,x,a)}function T(){u!==void 0&&(u.geometry.dispose(),u.material.dispose(),u=void 0),l!==void 0&&(l.geometry.dispose(),l.material.dispose(),l=void 0)}return{getClearColor:function(){return o},setClearColor:function(S,x=1){o.set(S),c=x,p(o,c)},getClearAlpha:function(){return c},setClearAlpha:function(S){c=S,p(o,c)},render:v,addToRenderList:m,dispose:T}}function $M(i,e){const t=i.getParameter(i.MAX_VERTEX_ATTRIBS),n={},r=h(null);let s=r,a=!1;function o(y,P,G,U,k){let W=!1;const X=f(U,G,P);s!==X&&(s=X,l(s.object)),W=d(y,U,G,k),W&&g(y,U,G,k),k!==null&&e.update(k,i.ELEMENT_ARRAY_BUFFER),(W||a)&&(a=!1,x(y,P,G,U),k!==null&&i.bindBuffer(i.ELEMENT_ARRAY_BUFFER,e.get(k).buffer))}function c(){return i.createVertexArray()}function l(y){return i.bindVertexArray(y)}function u(y){return i.deleteVertexArray(y)}function f(y,P,G){const U=G.wireframe===!0;let k=n[y.id];k===void 0&&(k={},n[y.id]=k);let W=k[P.id];W===void 0&&(W={},k[P.id]=W);let X=W[U];return X===void 0&&(X=h(c()),W[U]=X),X}function h(y){const P=[],G=[],U=[];for(let k=0;k<t;k++)P[k]=0,G[k]=0,U[k]=0;return{geometry:null,program:null,wireframe:!1,newAttributes:P,enabledAttributes:G,attributeDivisors:U,object:y,attributes:{},index:null}}function d(y,P,G,U){const k=s.attributes,W=P.attributes;let X=0;const $=G.getAttributes();for(const Z in $)if($[Z].location>=0){const de=k[Z];let ye=W[Z];if(ye===void 0&&(Z==="instanceMatrix"&&y.instanceMatrix&&(ye=y.instanceMatrix),Z==="instanceColor"&&y.instanceColor&&(ye=y.instanceColor)),de===void 0||de.attribute!==ye||ye&&de.data!==ye.data)return!0;X++}return s.attributesNum!==X||s.index!==U}function g(y,P,G,U){const k={},W=P.attributes;let X=0;const $=G.getAttributes();for(const Z in $)if($[Z].location>=0){let de=W[Z];de===void 0&&(Z==="instanceMatrix"&&y.instanceMatrix&&(de=y.instanceMatrix),Z==="instanceColor"&&y.instanceColor&&(de=y.instanceColor));const ye={};ye.attribute=de,de&&de.data&&(ye.data=de.data),k[Z]=ye,X++}s.attributes=k,s.attributesNum=X,s.index=U}function v(){const y=s.newAttributes;for(let P=0,G=y.length;P<G;P++)y[P]=0}function m(y){p(y,0)}function p(y,P){const G=s.newAttributes,U=s.enabledAttributes,k=s.attributeDivisors;G[y]=1,U[y]===0&&(i.enableVertexAttribArray(y),U[y]=1),k[y]!==P&&(i.vertexAttribDivisor(y,P),k[y]=P)}function T(){const y=s.newAttributes,P=s.enabledAttributes;for(let G=0,U=P.length;G<U;G++)P[G]!==y[G]&&(i.disableVertexAttribArray(G),P[G]=0)}function S(y,P,G,U,k,W,X){X===!0?i.vertexAttribIPointer(y,P,G,k,W):i.vertexAttribPointer(y,P,G,U,k,W)}function x(y,P,G,U){v();const k=U.attributes,W=G.getAttributes(),X=P.defaultAttributeValues;for(const $ in W){const Z=W[$];if(Z.location>=0){let oe=k[$];if(oe===void 0&&($==="instanceMatrix"&&y.instanceMatrix&&(oe=y.instanceMatrix),$==="instanceColor"&&y.instanceColor&&(oe=y.instanceColor)),oe!==void 0){const de=oe.normalized,ye=oe.itemSize,Ue=e.get(oe);if(Ue===void 0)continue;const nt=Ue.buffer,ct=Ue.type,Ve=Ue.bytesPerElement,q=ct===i.INT||ct===i.UNSIGNED_INT||oe.gpuType===Vl;if(oe.isInterleavedBufferAttribute){const K=oe.data,ge=K.stride,Ce=oe.offset;if(K.isInstancedInterleavedBuffer){for(let Me=0;Me<Z.locationSize;Me++)p(Z.location+Me,K.meshPerAttribute);y.isInstancedMesh!==!0&&U._maxInstanceCount===void 0&&(U._maxInstanceCount=K.meshPerAttribute*K.count)}else for(let Me=0;Me<Z.locationSize;Me++)m(Z.location+Me);i.bindBuffer(i.ARRAY_BUFFER,nt);for(let Me=0;Me<Z.locationSize;Me++)S(Z.location+Me,ye/Z.locationSize,ct,de,ge*Ve,(Ce+ye/Z.locationSize*Me)*Ve,q)}else{if(oe.isInstancedBufferAttribute){for(let K=0;K<Z.locationSize;K++)p(Z.location+K,oe.meshPerAttribute);y.isInstancedMesh!==!0&&U._maxInstanceCount===void 0&&(U._maxInstanceCount=oe.meshPerAttribute*oe.count)}else for(let K=0;K<Z.locationSize;K++)m(Z.location+K);i.bindBuffer(i.ARRAY_BUFFER,nt);for(let K=0;K<Z.locationSize;K++)S(Z.location+K,ye/Z.locationSize,ct,de,ye*Ve,ye/Z.locationSize*K*Ve,q)}}else if(X!==void 0){const de=X[$];if(de!==void 0)switch(de.length){case 2:i.vertexAttrib2fv(Z.location,de);break;case 3:i.vertexAttrib3fv(Z.location,de);break;case 4:i.vertexAttrib4fv(Z.location,de);break;default:i.vertexAttrib1fv(Z.location,de)}}}}T()}function w(){L();for(const y in n){const P=n[y];for(const G in P){const U=P[G];for(const k in U)u(U[k].object),delete U[k];delete P[G]}delete n[y]}}function A(y){if(n[y.id]===void 0)return;const P=n[y.id];for(const G in P){const U=P[G];for(const k in U)u(U[k].object),delete U[k];delete P[G]}delete n[y.id]}function R(y){for(const P in n){const G=n[P];if(G[y.id]===void 0)continue;const U=G[y.id];for(const k in U)u(U[k].object),delete U[k];delete G[y.id]}}function L(){E(),a=!0,s!==r&&(s=r,l(s.object))}function E(){r.geometry=null,r.program=null,r.wireframe=!1}return{setup:o,reset:L,resetDefaultState:E,dispose:w,releaseStatesOfGeometry:A,releaseStatesOfProgram:R,initAttributes:v,enableAttribute:m,disableUnusedAttributes:T}}function eS(i,e,t){let n;function r(l){n=l}function s(l,u){i.drawArrays(n,l,u),t.update(u,n,1)}function a(l,u,f){f!==0&&(i.drawArraysInstanced(n,l,u,f),t.update(u,n,f))}function o(l,u,f){if(f===0)return;e.get("WEBGL_multi_draw").multiDrawArraysWEBGL(n,l,0,u,0,f);let d=0;for(let g=0;g<f;g++)d+=u[g];t.update(d,n,1)}function c(l,u,f,h){if(f===0)return;const d=e.get("WEBGL_multi_draw");if(d===null)for(let g=0;g<l.length;g++)a(l[g],u[g],h[g]);else{d.multiDrawArraysInstancedWEBGL(n,l,0,u,0,h,0,f);let g=0;for(let v=0;v<f;v++)g+=u[v]*h[v];t.update(g,n,1)}}this.setMode=r,this.render=s,this.renderInstances=a,this.renderMultiDraw=o,this.renderMultiDrawInstances=c}function tS(i,e,t,n){let r;function s(){if(r!==void 0)return r;if(e.has("EXT_texture_filter_anisotropic")===!0){const R=e.get("EXT_texture_filter_anisotropic");r=i.getParameter(R.MAX_TEXTURE_MAX_ANISOTROPY_EXT)}else r=0;return r}function a(R){return!(R!==En&&n.convert(R)!==i.getParameter(i.IMPLEMENTATION_COLOR_READ_FORMAT))}function o(R){const L=R===Ws&&(e.has("EXT_color_buffer_half_float")||e.has("EXT_color_buffer_float"));return!(R!==qn&&n.convert(R)!==i.getParameter(i.IMPLEMENTATION_COLOR_READ_TYPE)&&R!==Dn&&!L)}function c(R){if(R==="highp"){if(i.getShaderPrecisionFormat(i.VERTEX_SHADER,i.HIGH_FLOAT).precision>0&&i.getShaderPrecisionFormat(i.FRAGMENT_SHADER,i.HIGH_FLOAT).precision>0)return"highp";R="mediump"}return R==="mediump"&&i.getShaderPrecisionFormat(i.VERTEX_SHADER,i.MEDIUM_FLOAT).precision>0&&i.getShaderPrecisionFormat(i.FRAGMENT_SHADER,i.MEDIUM_FLOAT).precision>0?"mediump":"lowp"}let l=t.precision!==void 0?t.precision:"highp";const u=c(l);u!==l&&(console.warn("THREE.WebGLRenderer:",l,"not supported, using",u,"instead."),l=u);const f=t.logarithmicDepthBuffer===!0,h=t.reversedDepthBuffer===!0&&e.has("EXT_clip_control"),d=i.getParameter(i.MAX_TEXTURE_IMAGE_UNITS),g=i.getParameter(i.MAX_VERTEX_TEXTURE_IMAGE_UNITS),v=i.getParameter(i.MAX_TEXTURE_SIZE),m=i.getParameter(i.MAX_CUBE_MAP_TEXTURE_SIZE),p=i.getParameter(i.MAX_VERTEX_ATTRIBS),T=i.getParameter(i.MAX_VERTEX_UNIFORM_VECTORS),S=i.getParameter(i.MAX_VARYING_VECTORS),x=i.getParameter(i.MAX_FRAGMENT_UNIFORM_VECTORS),w=g>0,A=i.getParameter(i.MAX_SAMPLES);return{isWebGL2:!0,getMaxAnisotropy:s,getMaxPrecision:c,textureFormatReadable:a,textureTypeReadable:o,precision:l,logarithmicDepthBuffer:f,reversedDepthBuffer:h,maxTextures:d,maxVertexTextures:g,maxTextureSize:v,maxCubemapSize:m,maxAttributes:p,maxVertexUniforms:T,maxVaryings:S,maxFragmentUniforms:x,vertexTextures:w,maxSamples:A}}function nS(i){const e=this;let t=null,n=0,r=!1,s=!1;const a=new pr,o=new Fe,c={value:null,needsUpdate:!1};this.uniform=c,this.numPlanes=0,this.numIntersection=0,this.init=function(f,h){const d=f.length!==0||h||n!==0||r;return r=h,n=f.length,d},this.beginShadows=function(){s=!0,u(null)},this.endShadows=function(){s=!1},this.setGlobalState=function(f,h){t=u(f,h,0)},this.setState=function(f,h,d){const g=f.clippingPlanes,v=f.clipIntersection,m=f.clipShadows,p=i.get(f);if(!r||g===null||g.length===0||s&&!m)s?u(null):l();else{const T=s?0:n,S=T*4;let x=p.clippingState||null;c.value=x,x=u(g,h,S,d);for(let w=0;w!==S;++w)x[w]=t[w];p.clippingState=x,this.numIntersection=v?this.numPlanes:0,this.numPlanes+=T}};function l(){c.value!==t&&(c.value=t,c.needsUpdate=n>0),e.numPlanes=n,e.numIntersection=0}function u(f,h,d,g){const v=f!==null?f.length:0;let m=null;if(v!==0){if(m=c.value,g!==!0||m===null){const p=d+v*4,T=h.matrixWorldInverse;o.getNormalMatrix(T),(m===null||m.length<p)&&(m=new Float32Array(p));for(let S=0,x=d;S!==v;++S,x+=4)a.copy(f[S]).applyMatrix4(T,o),a.normal.toArray(m,x),m[x+3]=a.constant}c.value=m,c.needsUpdate=!0}return e.numPlanes=v,e.numIntersection=0,m}}function iS(i){let e=new WeakMap;function t(a,o){return o===Hl?a.mapping=kr:o===Gl&&(a.mapping=zr),a}function n(a){if(a&&a.isTexture){const o=a.mapping;if(o===Hl||o===Gl)if(e.has(a)){const c=e.get(a).texture;return t(c,a.mapping)}else{const c=a.image;if(c&&c.height>0){const l=new t0(c.height);return l.fromEquirectangularTexture(i,a),e.set(a,l),a.addEventListener("dispose",r),t(l.texture,a.mapping)}else return null}}return a}function r(a){const o=a.target;o.removeEventListener("dispose",r);const c=e.get(o);c!==void 0&&(e.delete(o),c.dispose())}function s(){e=new WeakMap}return{get:n,dispose:s}}const ds=4,Yd=[.125,.215,.35,.446,.526,.582],vr=20,hu=new Po,jd=new Pe;let du=null,pu=0,mu=0,gu=!1;const _r=(1+Math.sqrt(5))/2,ps=1/_r,Zd=[new N(-_r,ps,0),new N(_r,ps,0),new N(-ps,0,_r),new N(ps,0,_r),new N(0,_r,-ps),new N(0,_r,ps),new N(-1,1,-1),new N(1,1,-1),new N(-1,1,1),new N(1,1,1)],rS=new N;class qd{constructor(e){this._renderer=e,this._pingPongRenderTarget=null,this._lodMax=0,this._cubeSize=0,this._lodPlanes=[],this._sizeLods=[],this._sigmas=[],this._blurMaterial=null,this._cubemapMaterial=null,this._equirectMaterial=null,this._compileMaterial(this._blurMaterial)}fromScene(e,t=0,n=.1,r=100,s={}){const{size:a=256,position:o=rS}=s;du=this._renderer.getRenderTarget(),pu=this._renderer.getActiveCubeFace(),mu=this._renderer.getActiveMipmapLevel(),gu=this._renderer.xr.enabled,this._renderer.xr.enabled=!1,this._setSize(a);const c=this._allocateTargets();return c.depthBuffer=!0,this._sceneToCubeUV(e,n,r,c,o),t>0&&this._blur(c,0,0,t),this._applyPMREM(c),this._cleanup(c),c}fromEquirectangular(e,t=null){return this._fromTexture(e,t)}fromCubemap(e,t=null){return this._fromTexture(e,t)}compileCubemapShader(){this._cubemapMaterial===null&&(this._cubemapMaterial=Qd(),this._compileMaterial(this._cubemapMaterial))}compileEquirectangularShader(){this._equirectMaterial===null&&(this._equirectMaterial=Kd(),this._compileMaterial(this._equirectMaterial))}dispose(){this._dispose(),this._cubemapMaterial!==null&&this._cubemapMaterial.dispose(),this._equirectMaterial!==null&&this._equirectMaterial.dispose()}_setSize(e){this._lodMax=Math.floor(Math.log2(e)),this._cubeSize=Math.pow(2,this._lodMax)}_dispose(){this._blurMaterial!==null&&this._blurMaterial.dispose(),this._pingPongRenderTarget!==null&&this._pingPongRenderTarget.dispose();for(let e=0;e<this._lodPlanes.length;e++)this._lodPlanes[e].dispose()}_cleanup(e){this._renderer.setRenderTarget(du,pu,mu),this._renderer.xr.enabled=gu,e.scissorTest=!1,Lo(e,0,0,e.width,e.height)}_fromTexture(e,t){e.mapping===kr||e.mapping===zr?this._setSize(e.image.length===0?16:e.image[0].width||e.image[0].image.width):this._setSize(e.image.width/4),du=this._renderer.getRenderTarget(),pu=this._renderer.getActiveCubeFace(),mu=this._renderer.getActiveMipmapLevel(),gu=this._renderer.xr.enabled,this._renderer.xr.enabled=!1;const n=t||this._allocateTargets();return this._textureToCubeUV(e,n),this._applyPMREM(n),this._cleanup(n),n}_allocateTargets(){const e=3*Math.max(this._cubeSize,112),t=4*this._cubeSize,n={magFilter:hn,minFilter:hn,generateMipmaps:!1,type:Ws,format:En,colorSpace:Jt,depthBuffer:!1},r=Jd(e,t,n);if(this._pingPongRenderTarget===null||this._pingPongRenderTarget.width!==e||this._pingPongRenderTarget.height!==t){this._pingPongRenderTarget!==null&&this._dispose(),this._pingPongRenderTarget=Jd(e,t,n);const{_lodMax:s}=this;({sizeLods:this._sizeLods,lodPlanes:this._lodPlanes,sigmas:this._sigmas}=sS(s)),this._blurMaterial=aS(s,e,t)}return r}_compileMaterial(e){const t=new sn(this._lodPlanes[0],e);this._renderer.compile(t,hu)}_sceneToCubeUV(e,t,n,r,s){const c=new an(90,1,t,n),l=[1,-1,1,1,1,1],u=[1,1,1,-1,-1,-1],f=this._renderer,h=f.autoClear,d=f.toneMapping;f.getClearColor(jd),f.toneMapping=Ui,f.autoClear=!1,f.state.buffers.depth.getReversed()&&(f.setRenderTarget(r),f.clearDepth(),f.setRenderTarget(null));const v=new hr({name:"PMREM.Background",side:rn,depthWrite:!1,depthTest:!1}),m=new sn(new ra,v);let p=!1;const T=e.background;T?T.isColor&&(v.color.copy(T),e.background=null,p=!0):(v.color.copy(jd),p=!0);for(let S=0;S<6;S++){const x=S%3;x===0?(c.up.set(0,l[S],0),c.position.set(s.x,s.y,s.z),c.lookAt(s.x+u[S],s.y,s.z)):x===1?(c.up.set(0,0,l[S]),c.position.set(s.x,s.y,s.z),c.lookAt(s.x,s.y+u[S],s.z)):(c.up.set(0,l[S],0),c.position.set(s.x,s.y,s.z),c.lookAt(s.x,s.y,s.z+u[S]));const w=this._cubeSize;Lo(r,x*w,S>2?w:0,w,w),f.setRenderTarget(r),p&&f.render(m,c),f.render(e,c)}m.geometry.dispose(),m.material.dispose(),f.toneMapping=d,f.autoClear=h,e.background=T}_textureToCubeUV(e,t){const n=this._renderer,r=e.mapping===kr||e.mapping===zr;r?(this._cubemapMaterial===null&&(this._cubemapMaterial=Qd()),this._cubemapMaterial.uniforms.flipEnvMap.value=e.isRenderTargetTexture===!1?-1:1):this._equirectMaterial===null&&(this._equirectMaterial=Kd());const s=r?this._cubemapMaterial:this._equirectMaterial,a=new sn(this._lodPlanes[0],s),o=s.uniforms;o.envMap.value=e;const c=this._cubeSize;Lo(t,0,0,3*c,2*c),n.setRenderTarget(t),n.render(a,hu)}_applyPMREM(e){const t=this._renderer,n=t.autoClear;t.autoClear=!1;const r=this._lodPlanes.length;for(let s=1;s<r;s++){const a=Math.sqrt(this._sigmas[s]*this._sigmas[s]-this._sigmas[s-1]*this._sigmas[s-1]),o=Zd[(r-s-1)%Zd.length];this._blur(e,s-1,s,a,o)}t.autoClear=n}_blur(e,t,n,r,s){const a=this._pingPongRenderTarget;this._halfBlur(e,a,t,n,r,"latitudinal",s),this._halfBlur(a,e,n,n,r,"longitudinal",s)}_halfBlur(e,t,n,r,s,a,o){const c=this._renderer,l=this._blurMaterial;a!=="latitudinal"&&a!=="longitudinal"&&console.error("blur direction must be either latitudinal or longitudinal!");const u=3,f=new sn(this._lodPlanes[r],l),h=l.uniforms,d=this._sizeLods[n]-1,g=isFinite(s)?Math.PI/(2*d):2*Math.PI/(2*vr-1),v=s/g,m=isFinite(s)?1+Math.floor(u*v):vr;m>vr&&console.warn(`sigmaRadians, ${s}, is too large and will clip, as it requested ${m} samples when the maximum is set to ${vr}`);const p=[];let T=0;for(let R=0;R<vr;++R){const L=R/v,E=Math.exp(-L*L/2);p.push(E),R===0?T+=E:R<m&&(T+=2*E)}for(let R=0;R<p.length;R++)p[R]=p[R]/T;h.envMap.value=e.texture,h.samples.value=m,h.weights.value=p,h.latitudinal.value=a==="latitudinal",o&&(h.poleAxis.value=o);const{_lodMax:S}=this;h.dTheta.value=g,h.mipInt.value=S-n;const x=this._sizeLods[r],w=3*x*(r>S-ds?r-S+ds:0),A=4*(this._cubeSize-x);Lo(t,w,A,3*x,2*x),c.setRenderTarget(t),c.render(f,hu)}}function sS(i){const e=[],t=[],n=[];let r=i;const s=i-ds+1+Yd.length;for(let a=0;a<s;a++){const o=Math.pow(2,r);t.push(o);let c=1/o;a>i-ds?c=Yd[a-i+ds-1]:a===0&&(c=0),n.push(c);const l=1/(o-2),u=-l,f=1+l,h=[u,u,f,u,f,f,u,u,f,f,u,f],d=6,g=6,v=3,m=2,p=1,T=new Float32Array(v*g*d),S=new Float32Array(m*g*d),x=new Float32Array(p*g*d);for(let A=0;A<d;A++){const R=A%3*2/3-1,L=A>2?0:-1,E=[R,L,0,R+2/3,L,0,R+2/3,L+1,0,R,L,0,R+2/3,L+1,0,R,L+1,0];T.set(E,v*g*A),S.set(h,m*g*A);const y=[A,A,A,A,A,A];x.set(y,p*g*A)}const w=new $n;w.setAttribute("position",new Kt(T,v)),w.setAttribute("uv",new Kt(S,m)),w.setAttribute("faceIndex",new Kt(x,p)),e.push(w),r>ds&&r--}return{lodPlanes:e,sizeLods:t,sigmas:n}}function Jd(i,e,t){const n=new cr(i,e,t);return n.texture.mapping=Ya,n.texture.name="PMREM.cubeUv",n.scissorTest=!0,n}function Lo(i,e,t,n,r){i.viewport.set(e,t,n,r),i.scissor.set(e,t,n,r)}function aS(i,e,t){const n=new Float32Array(vr),r=new N(0,1,0);return new Wi({name:"SphericalGaussianBlur",defines:{n:vr,CUBEUV_TEXEL_WIDTH:1/e,CUBEUV_TEXEL_HEIGHT:1/t,CUBEUV_MAX_MIP:`${i}.0`},uniforms:{envMap:{value:null},samples:{value:1},weights:{value:n},latitudinal:{value:!1},dTheta:{value:0},mipInt:{value:0},poleAxis:{value:r}},vertexShader:vu(),fragmentShader:`

			precision mediump float;
			precision mediump int;

			varying vec3 vOutputDirection;

			uniform sampler2D envMap;
			uniform int samples;
			uniform float weights[ n ];
			uniform bool latitudinal;
			uniform float dTheta;
			uniform float mipInt;
			uniform vec3 poleAxis;

			#define ENVMAP_TYPE_CUBE_UV
			#include <cube_uv_reflection_fragment>

			vec3 getSample( float theta, vec3 axis ) {

				float cosTheta = cos( theta );
				// Rodrigues' axis-angle rotation
				vec3 sampleDirection = vOutputDirection * cosTheta
					+ cross( axis, vOutputDirection ) * sin( theta )
					+ axis * dot( axis, vOutputDirection ) * ( 1.0 - cosTheta );

				return bilinearCubeUV( envMap, sampleDirection, mipInt );

			}

			void main() {

				vec3 axis = latitudinal ? poleAxis : cross( poleAxis, vOutputDirection );

				if ( all( equal( axis, vec3( 0.0 ) ) ) ) {

					axis = vec3( vOutputDirection.z, 0.0, - vOutputDirection.x );

				}

				axis = normalize( axis );

				gl_FragColor = vec4( 0.0, 0.0, 0.0, 1.0 );
				gl_FragColor.rgb += weights[ 0 ] * getSample( 0.0, axis );

				for ( int i = 1; i < n; i++ ) {

					if ( i >= samples ) {

						break;

					}

					float theta = dTheta * float( i );
					gl_FragColor.rgb += weights[ i ] * getSample( -1.0 * theta, axis );
					gl_FragColor.rgb += weights[ i ] * getSample( theta, axis );

				}

			}
		`,blending:Ni,depthTest:!1,depthWrite:!1})}function Kd(){return new Wi({name:"EquirectangularToCubeUV",uniforms:{envMap:{value:null}},vertexShader:vu(),fragmentShader:`

			precision mediump float;
			precision mediump int;

			varying vec3 vOutputDirection;

			uniform sampler2D envMap;

			#include <common>

			void main() {

				vec3 outputDirection = normalize( vOutputDirection );
				vec2 uv = equirectUv( outputDirection );

				gl_FragColor = vec4( texture2D ( envMap, uv ).rgb, 1.0 );

			}
		`,blending:Ni,depthTest:!1,depthWrite:!1})}function Qd(){return new Wi({name:"CubemapToCubeUV",uniforms:{envMap:{value:null},flipEnvMap:{value:-1}},vertexShader:vu(),fragmentShader:`

			precision mediump float;
			precision mediump int;

			uniform float flipEnvMap;

			varying vec3 vOutputDirection;

			uniform samplerCube envMap;

			void main() {

				gl_FragColor = textureCube( envMap, vec3( flipEnvMap * vOutputDirection.x, vOutputDirection.yz ) );

			}
		`,blending:Ni,depthTest:!1,depthWrite:!1})}function vu(){return`

		precision mediump float;
		precision mediump int;

		attribute float faceIndex;

		varying vec3 vOutputDirection;

		// RH coordinate system; PMREM face-indexing convention
		vec3 getDirection( vec2 uv, float face ) {

			uv = 2.0 * uv - 1.0;

			vec3 direction = vec3( uv, 1.0 );

			if ( face == 0.0 ) {

				direction = direction.zyx; // ( 1, v, u ) pos x

			} else if ( face == 1.0 ) {

				direction = direction.xzy;
				direction.xz *= -1.0; // ( -u, 1, -v ) pos y

			} else if ( face == 2.0 ) {

				direction.x *= -1.0; // ( -u, v, 1 ) pos z

			} else if ( face == 3.0 ) {

				direction = direction.zyx;
				direction.xz *= -1.0; // ( -1, v, -u ) neg x

			} else if ( face == 4.0 ) {

				direction = direction.xzy;
				direction.xy *= -1.0; // ( -u, -1, v ) neg y

			} else if ( face == 5.0 ) {

				direction.z *= -1.0; // ( u, v, -1 ) neg z

			}

			return direction;

		}

		void main() {

			vOutputDirection = getDirection( uv, faceIndex );
			gl_Position = vec4( position, 1.0 );

		}
	`}function oS(i){let e=new WeakMap,t=null;function n(o){if(o&&o.isTexture){const c=o.mapping,l=c===Hl||c===Gl,u=c===kr||c===zr;if(l||u){let f=e.get(o);const h=f!==void 0?f.texture.pmremVersion:0;if(o.isRenderTargetTexture&&o.pmremVersion!==h)return t===null&&(t=new qd(i)),f=l?t.fromEquirectangular(o,f):t.fromCubemap(o,f),f.texture.pmremVersion=o.pmremVersion,e.set(o,f),f.texture;if(f!==void 0)return f.texture;{const d=o.image;return l&&d&&d.height>0||u&&d&&r(d)?(t===null&&(t=new qd(i)),f=l?t.fromEquirectangular(o):t.fromCubemap(o),f.texture.pmremVersion=o.pmremVersion,e.set(o,f),o.addEventListener("dispose",s),f.texture):null}}}return o}function r(o){let c=0;const l=6;for(let u=0;u<l;u++)o[u]!==void 0&&c++;return c===l}function s(o){const c=o.target;c.removeEventListener("dispose",s);const l=e.get(c);l!==void 0&&(e.delete(c),l.dispose())}function a(){e=new WeakMap,t!==null&&(t.dispose(),t=null)}return{get:n,dispose:a}}function lS(i){const e={};function t(n){if(e[n]!==void 0)return e[n];let r;switch(n){case"WEBGL_depth_texture":r=i.getExtension("WEBGL_depth_texture")||i.getExtension("MOZ_WEBGL_depth_texture")||i.getExtension("WEBKIT_WEBGL_depth_texture");break;case"EXT_texture_filter_anisotropic":r=i.getExtension("EXT_texture_filter_anisotropic")||i.getExtension("MOZ_EXT_texture_filter_anisotropic")||i.getExtension("WEBKIT_EXT_texture_filter_anisotropic");break;case"WEBGL_compressed_texture_s3tc":r=i.getExtension("WEBGL_compressed_texture_s3tc")||i.getExtension("MOZ_WEBGL_compressed_texture_s3tc")||i.getExtension("WEBKIT_WEBGL_compressed_texture_s3tc");break;case"WEBGL_compressed_texture_pvrtc":r=i.getExtension("WEBGL_compressed_texture_pvrtc")||i.getExtension("WEBKIT_WEBGL_compressed_texture_pvrtc");break;default:r=i.getExtension(n)}return e[n]=r,r}return{has:function(n){return t(n)!==null},init:function(){t("EXT_color_buffer_float"),t("WEBGL_clip_cull_distance"),t("OES_texture_float_linear"),t("EXT_color_buffer_half_float"),t("WEBGL_multisampled_render_to_texture"),t("WEBGL_render_shared_exponent")},get:function(n){const r=t(n);return r===null&&$s("THREE.WebGLRenderer: "+n+" extension not supported."),r}}}function cS(i,e,t,n){const r={},s=new WeakMap;function a(f){const h=f.target;h.index!==null&&e.remove(h.index);for(const g in h.attributes)e.remove(h.attributes[g]);h.removeEventListener("dispose",a),delete r[h.id];const d=s.get(h);d&&(e.remove(d),s.delete(h)),n.releaseStatesOfGeometry(h),h.isInstancedBufferGeometry===!0&&delete h._maxInstanceCount,t.memory.geometries--}function o(f,h){return r[h.id]===!0||(h.addEventListener("dispose",a),r[h.id]=!0,t.memory.geometries++),h}function c(f){const h=f.attributes;for(const d in h)e.update(h[d],i.ARRAY_BUFFER)}function l(f){const h=[],d=f.index,g=f.attributes.position;let v=0;if(d!==null){const T=d.array;v=d.version;for(let S=0,x=T.length;S<x;S+=3){const w=T[S+0],A=T[S+1],R=T[S+2];h.push(w,A,A,R,R,w)}}else if(g!==void 0){const T=g.array;v=g.version;for(let S=0,x=T.length/3-1;S<x;S+=3){const w=S+0,A=S+1,R=S+2;h.push(w,A,A,R,R,w)}}else return;const m=new(Xh(h)?od:ad)(h,1);m.version=v;const p=s.get(f);p&&e.remove(p),s.set(f,m)}function u(f){const h=s.get(f);if(h){const d=f.index;d!==null&&h.version<d.version&&l(f)}else l(f);return s.get(f)}return{get:o,update:c,getWireframeAttribute:u}}function uS(i,e,t){let n;function r(h){n=h}let s,a;function o(h){s=h.type,a=h.bytesPerElement}function c(h,d){i.drawElements(n,d,s,h*a),t.update(d,n,1)}function l(h,d,g){g!==0&&(i.drawElementsInstanced(n,d,s,h*a,g),t.update(d,n,g))}function u(h,d,g){if(g===0)return;e.get("WEBGL_multi_draw").multiDrawElementsWEBGL(n,d,0,s,h,0,g);let m=0;for(let p=0;p<g;p++)m+=d[p];t.update(m,n,1)}function f(h,d,g,v){if(g===0)return;const m=e.get("WEBGL_multi_draw");if(m===null)for(let p=0;p<h.length;p++)l(h[p]/a,d[p],v[p]);else{m.multiDrawElementsInstancedWEBGL(n,d,0,s,h,0,v,0,g);let p=0;for(let T=0;T<g;T++)p+=d[T]*v[T];t.update(p,n,1)}}this.setMode=r,this.setIndex=o,this.render=c,this.renderInstances=l,this.renderMultiDraw=u,this.renderMultiDrawInstances=f}function fS(i){const e={geometries:0,textures:0},t={frame:0,calls:0,triangles:0,points:0,lines:0};function n(s,a,o){switch(t.calls++,a){case i.TRIANGLES:t.triangles+=o*(s/3);break;case i.LINES:t.lines+=o*(s/2);break;case i.LINE_STRIP:t.lines+=o*(s-1);break;case i.LINE_LOOP:t.lines+=o*s;break;case i.POINTS:t.points+=o*s;break;default:console.error("THREE.WebGLInfo: Unknown draw mode:",a);break}}function r(){t.calls=0,t.triangles=0,t.points=0,t.lines=0}return{memory:e,render:t,programs:null,autoReset:!0,reset:r,update:n}}function hS(i,e,t){const n=new WeakMap,r=new Qe;function s(a,o,c){const l=a.morphTargetInfluences,u=o.morphAttributes.position||o.morphAttributes.normal||o.morphAttributes.color,f=u!==void 0?u.length:0;let h=n.get(o);if(h===void 0||h.count!==f){let E=function(){R.dispose(),n.delete(o),o.removeEventListener("dispose",E)};h!==void 0&&h.texture.dispose();const d=o.morphAttributes.position!==void 0,g=o.morphAttributes.normal!==void 0,v=o.morphAttributes.color!==void 0,m=o.morphAttributes.position||[],p=o.morphAttributes.normal||[],T=o.morphAttributes.color||[];let S=0;d===!0&&(S=1),g===!0&&(S=2),v===!0&&(S=3);let x=o.attributes.position.count*S,w=1;x>e.maxTextureSize&&(w=Math.ceil(x/e.maxTextureSize),x=e.maxTextureSize);const A=new Float32Array(x*w*4*f),R=new qh(A,x,w,f);R.type=Dn,R.needsUpdate=!0;const L=S*4;for(let y=0;y<f;y++){const P=m[y],G=p[y],U=T[y],k=x*w*4*y;for(let W=0;W<P.count;W++){const X=W*L;d===!0&&(r.fromBufferAttribute(P,W),A[k+X+0]=r.x,A[k+X+1]=r.y,A[k+X+2]=r.z,A[k+X+3]=0),g===!0&&(r.fromBufferAttribute(G,W),A[k+X+4]=r.x,A[k+X+5]=r.y,A[k+X+6]=r.z,A[k+X+7]=0),v===!0&&(r.fromBufferAttribute(U,W),A[k+X+8]=r.x,A[k+X+9]=r.y,A[k+X+10]=r.z,A[k+X+11]=U.itemSize===4?r.w:1)}}h={count:f,texture:R,size:new Xe(x,w)},n.set(o,h),o.addEventListener("dispose",E)}if(a.isInstancedMesh===!0&&a.morphTexture!==null)c.getUniforms().setValue(i,"morphTexture",a.morphTexture,t);else{let d=0;for(let v=0;v<l.length;v++)d+=l[v];const g=o.morphTargetsRelative?1:1-d;c.getUniforms().setValue(i,"morphTargetBaseInfluence",g),c.getUniforms().setValue(i,"morphTargetInfluences",l)}c.getUniforms().setValue(i,"morphTargetsTexture",h.texture,t),c.getUniforms().setValue(i,"morphTargetsTextureSize",h.size)}return{update:s}}function dS(i,e,t,n){let r=new WeakMap;function s(c){const l=n.render.frame,u=c.geometry,f=e.get(c,u);if(r.get(f)!==l&&(e.update(f),r.set(f,l)),c.isInstancedMesh&&(c.hasEventListener("dispose",o)===!1&&c.addEventListener("dispose",o),r.get(c)!==l&&(t.update(c.instanceMatrix,i.ARRAY_BUFFER),c.instanceColor!==null&&t.update(c.instanceColor,i.ARRAY_BUFFER),r.set(c,l))),c.isSkinnedMesh){const h=c.skeleton;r.get(h)!==l&&(h.update(),r.set(h,l))}return f}function a(){r=new WeakMap}function o(c){const l=c.target;l.removeEventListener("dispose",o),t.remove(l.instanceMatrix),l.instanceColor!==null&&t.remove(l.instanceColor)}return{update:s,dispose:a}}const $d=new It,ep=new Nd(1,1),tp=new qh,np=new B_,ip=new md,rp=[],sp=[],ap=new Float32Array(16),op=new Float32Array(9),lp=new Float32Array(4);function ms(i,e,t){const n=i[0];if(n<=0||n>0)return i;const r=e*t;let s=rp[r];if(s===void 0&&(s=new Float32Array(r),rp[r]=s),e!==0){n.toArray(s,0);for(let a=1,o=0;a!==e;++a)o+=t,i[a].toArray(s,o)}return s}function At(i,e){if(i.length!==e.length)return!1;for(let t=0,n=i.length;t<n;t++)if(i[t]!==e[t])return!1;return!0}function bt(i,e){for(let t=0,n=e.length;t<n;t++)i[t]=e[t]}function No(i,e){let t=sp[e];t===void 0&&(t=new Int32Array(e),sp[e]=t);for(let n=0;n!==e;++n)t[n]=i.allocateTextureUnit();return t}function pS(i,e){const t=this.cache;t[0]!==e&&(i.uniform1f(this.addr,e),t[0]=e)}function mS(i,e){const t=this.cache;if(e.x!==void 0)(t[0]!==e.x||t[1]!==e.y)&&(i.uniform2f(this.addr,e.x,e.y),t[0]=e.x,t[1]=e.y);else{if(At(t,e))return;i.uniform2fv(this.addr,e),bt(t,e)}}function gS(i,e){const t=this.cache;if(e.x!==void 0)(t[0]!==e.x||t[1]!==e.y||t[2]!==e.z)&&(i.uniform3f(this.addr,e.x,e.y,e.z),t[0]=e.x,t[1]=e.y,t[2]=e.z);else if(e.r!==void 0)(t[0]!==e.r||t[1]!==e.g||t[2]!==e.b)&&(i.uniform3f(this.addr,e.r,e.g,e.b),t[0]=e.r,t[1]=e.g,t[2]=e.b);else{if(At(t,e))return;i.uniform3fv(this.addr,e),bt(t,e)}}function vS(i,e){const t=this.cache;if(e.x!==void 0)(t[0]!==e.x||t[1]!==e.y||t[2]!==e.z||t[3]!==e.w)&&(i.uniform4f(this.addr,e.x,e.y,e.z,e.w),t[0]=e.x,t[1]=e.y,t[2]=e.z,t[3]=e.w);else{if(At(t,e))return;i.uniform4fv(this.addr,e),bt(t,e)}}function _S(i,e){const t=this.cache,n=e.elements;if(n===void 0){if(At(t,e))return;i.uniformMatrix2fv(this.addr,!1,e),bt(t,e)}else{if(At(t,n))return;lp.set(n),i.uniformMatrix2fv(this.addr,!1,lp),bt(t,n)}}function xS(i,e){const t=this.cache,n=e.elements;if(n===void 0){if(At(t,e))return;i.uniformMatrix3fv(this.addr,!1,e),bt(t,e)}else{if(At(t,n))return;op.set(n),i.uniformMatrix3fv(this.addr,!1,op),bt(t,n)}}function MS(i,e){const t=this.cache,n=e.elements;if(n===void 0){if(At(t,e))return;i.uniformMatrix4fv(this.addr,!1,e),bt(t,e)}else{if(At(t,n))return;ap.set(n),i.uniformMatrix4fv(this.addr,!1,ap),bt(t,n)}}function SS(i,e){const t=this.cache;t[0]!==e&&(i.uniform1i(this.addr,e),t[0]=e)}function ES(i,e){const t=this.cache;if(e.x!==void 0)(t[0]!==e.x||t[1]!==e.y)&&(i.uniform2i(this.addr,e.x,e.y),t[0]=e.x,t[1]=e.y);else{if(At(t,e))return;i.uniform2iv(this.addr,e),bt(t,e)}}function yS(i,e){const t=this.cache;if(e.x!==void 0)(t[0]!==e.x||t[1]!==e.y||t[2]!==e.z)&&(i.uniform3i(this.addr,e.x,e.y,e.z),t[0]=e.x,t[1]=e.y,t[2]=e.z);else{if(At(t,e))return;i.uniform3iv(this.addr,e),bt(t,e)}}function TS(i,e){const t=this.cache;if(e.x!==void 0)(t[0]!==e.x||t[1]!==e.y||t[2]!==e.z||t[3]!==e.w)&&(i.uniform4i(this.addr,e.x,e.y,e.z,e.w),t[0]=e.x,t[1]=e.y,t[2]=e.z,t[3]=e.w);else{if(At(t,e))return;i.uniform4iv(this.addr,e),bt(t,e)}}function AS(i,e){const t=this.cache;t[0]!==e&&(i.uniform1ui(this.addr,e),t[0]=e)}function bS(i,e){const t=this.cache;if(e.x!==void 0)(t[0]!==e.x||t[1]!==e.y)&&(i.uniform2ui(this.addr,e.x,e.y),t[0]=e.x,t[1]=e.y);else{if(At(t,e))return;i.uniform2uiv(this.addr,e),bt(t,e)}}function wS(i,e){const t=this.cache;if(e.x!==void 0)(t[0]!==e.x||t[1]!==e.y||t[2]!==e.z)&&(i.uniform3ui(this.addr,e.x,e.y,e.z),t[0]=e.x,t[1]=e.y,t[2]=e.z);else{if(At(t,e))return;i.uniform3uiv(this.addr,e),bt(t,e)}}function RS(i,e){const t=this.cache;if(e.x!==void 0)(t[0]!==e.x||t[1]!==e.y||t[2]!==e.z||t[3]!==e.w)&&(i.uniform4ui(this.addr,e.x,e.y,e.z,e.w),t[0]=e.x,t[1]=e.y,t[2]=e.z,t[3]=e.w);else{if(At(t,e))return;i.uniform4uiv(this.addr,e),bt(t,e)}}function CS(i,e,t){const n=this.cache,r=t.allocateTextureUnit();n[0]!==r&&(i.uniform1i(this.addr,r),n[0]=r);let s;this.type===i.SAMPLER_2D_SHADOW?(ep.compareFunction=Hh,s=ep):s=$d,t.setTexture2D(e||s,r)}function IS(i,e,t){const n=this.cache,r=t.allocateTextureUnit();n[0]!==r&&(i.uniform1i(this.addr,r),n[0]=r),t.setTexture3D(e||np,r)}function PS(i,e,t){const n=this.cache,r=t.allocateTextureUnit();n[0]!==r&&(i.uniform1i(this.addr,r),n[0]=r),t.setTextureCube(e||ip,r)}function DS(i,e,t){const n=this.cache,r=t.allocateTextureUnit();n[0]!==r&&(i.uniform1i(this.addr,r),n[0]=r),t.setTexture2DArray(e||tp,r)}function LS(i){switch(i){case 5126:return pS;case 35664:return mS;case 35665:return gS;case 35666:return vS;case 35674:return _S;case 35675:return xS;case 35676:return MS;case 5124:case 35670:return SS;case 35667:case 35671:return ES;case 35668:case 35672:return yS;case 35669:case 35673:return TS;case 5125:return AS;case 36294:return bS;case 36295:return wS;case 36296:return RS;case 35678:case 36198:case 36298:case 36306:case 35682:return CS;case 35679:case 36299:case 36307:return IS;case 35680:case 36300:case 36308:case 36293:return PS;case 36289:case 36303:case 36311:case 36292:return DS}}function NS(i,e){i.uniform1fv(this.addr,e)}function US(i,e){const t=ms(e,this.size,2);i.uniform2fv(this.addr,t)}function OS(i,e){const t=ms(e,this.size,3);i.uniform3fv(this.addr,t)}function FS(i,e){const t=ms(e,this.size,4);i.uniform4fv(this.addr,t)}function BS(i,e){const t=ms(e,this.size,4);i.uniformMatrix2fv(this.addr,!1,t)}function kS(i,e){const t=ms(e,this.size,9);i.uniformMatrix3fv(this.addr,!1,t)}function zS(i,e){const t=ms(e,this.size,16);i.uniformMatrix4fv(this.addr,!1,t)}function HS(i,e){i.uniform1iv(this.addr,e)}function GS(i,e){i.uniform2iv(this.addr,e)}function VS(i,e){i.uniform3iv(this.addr,e)}function WS(i,e){i.uniform4iv(this.addr,e)}function XS(i,e){i.uniform1uiv(this.addr,e)}function YS(i,e){i.uniform2uiv(this.addr,e)}function jS(i,e){i.uniform3uiv(this.addr,e)}function ZS(i,e){i.uniform4uiv(this.addr,e)}function qS(i,e,t){const n=this.cache,r=e.length,s=No(t,r);At(n,s)||(i.uniform1iv(this.addr,s),bt(n,s));for(let a=0;a!==r;++a)t.setTexture2D(e[a]||$d,s[a])}function JS(i,e,t){const n=this.cache,r=e.length,s=No(t,r);At(n,s)||(i.uniform1iv(this.addr,s),bt(n,s));for(let a=0;a!==r;++a)t.setTexture3D(e[a]||np,s[a])}function KS(i,e,t){const n=this.cache,r=e.length,s=No(t,r);At(n,s)||(i.uniform1iv(this.addr,s),bt(n,s));for(let a=0;a!==r;++a)t.setTextureCube(e[a]||ip,s[a])}function QS(i,e,t){const n=this.cache,r=e.length,s=No(t,r);At(n,s)||(i.uniform1iv(this.addr,s),bt(n,s));for(let a=0;a!==r;++a)t.setTexture2DArray(e[a]||tp,s[a])}function $S(i){switch(i){case 5126:return NS;case 35664:return US;case 35665:return OS;case 35666:return FS;case 35674:return BS;case 35675:return kS;case 35676:return zS;case 5124:case 35670:return HS;case 35667:case 35671:return GS;case 35668:case 35672:return VS;case 35669:case 35673:return WS;case 5125:return XS;case 36294:return YS;case 36295:return jS;case 36296:return ZS;case 35678:case 36198:case 36298:case 36306:case 35682:return qS;case 35679:case 36299:case 36307:return JS;case 35680:case 36300:case 36308:case 36293:return KS;case 36289:case 36303:case 36311:case 36292:return QS}}class eE{constructor(e,t,n){this.id=e,this.addr=n,this.cache=[],this.type=t.type,this.setValue=LS(t.type)}}class tE{constructor(e,t,n){this.id=e,this.addr=n,this.cache=[],this.type=t.type,this.size=t.size,this.setValue=$S(t.type)}}class nE{constructor(e){this.id=e,this.seq=[],this.map={}}setValue(e,t,n){const r=this.seq;for(let s=0,a=r.length;s!==a;++s){const o=r[s];o.setValue(e,t[o.id],n)}}}const _u=/(\w+)(\])?(\[|\.)?/g;function cp(i,e){i.seq.push(e),i.map[e.id]=e}function iE(i,e,t){const n=i.name,r=n.length;for(_u.lastIndex=0;;){const s=_u.exec(n),a=_u.lastIndex;let o=s[1];const c=s[2]==="]",l=s[3];if(c&&(o=o|0),l===void 0||l==="["&&a+2===r){cp(t,l===void 0?new eE(o,i,e):new tE(o,i,e));break}else{let f=t.map[o];f===void 0&&(f=new nE(o),cp(t,f)),t=f}}}class Uo{constructor(e,t){this.seq=[],this.map={};const n=e.getProgramParameter(t,e.ACTIVE_UNIFORMS);for(let r=0;r<n;++r){const s=e.getActiveUniform(t,r),a=e.getUniformLocation(t,s.name);iE(s,a,this)}}setValue(e,t,n,r){const s=this.map[t];s!==void 0&&s.setValue(e,n,r)}setOptional(e,t,n){const r=t[n];r!==void 0&&this.setValue(e,n,r)}static upload(e,t,n,r){for(let s=0,a=t.length;s!==a;++s){const o=t[s],c=n[o.id];c.needsUpdate!==!1&&o.setValue(e,c.value,r)}}static seqWithValue(e,t){const n=[];for(let r=0,s=e.length;r!==s;++r){const a=e[r];a.id in t&&n.push(a)}return n}}function up(i,e,t){const n=i.createShader(e);return i.shaderSource(n,t),i.compileShader(n),n}const rE=37297;let sE=0;function aE(i,e){const t=i.split(`
`),n=[],r=Math.max(e-6,0),s=Math.min(e+6,t.length);for(let a=r;a<s;a++){const o=a+1;n.push(`${o===e?">":" "} ${o}: ${t[a]}`)}return n.join(`
`)}const fp=new Fe;function oE(i){Ze._getMatrix(fp,Ze.workingColorSpace,i);const e=`mat3( ${fp.elements.map(t=>t.toFixed(4))} )`;switch(Ze.getTransfer(i)){case $a:return[e,"LinearTransferOETF"];case rt:return[e,"sRGBTransferOETF"];default:return console.warn("THREE.WebGLProgram: Unsupported color space: ",i),[e,"LinearTransferOETF"]}}function hp(i,e,t){const n=i.getShaderParameter(e,i.COMPILE_STATUS),s=(i.getShaderInfoLog(e)||"").trim();if(n&&s==="")return"";const a=/ERROR: 0:(\d+)/.exec(s);if(a){const o=parseInt(a[1]);return t.toUpperCase()+`

`+s+`

`+aE(i.getShaderSource(e),o)}else return s}function lE(i,e){const t=oE(e);return[`vec4 ${i}( vec4 value ) {`,`	return ${t[1]}( vec4( value.rgb * ${t[0]}, value.a ) );`,"}"].join(`
`)}function cE(i,e){let t;switch(e){case Zv:t="Linear";break;case qv:t="Reinhard";break;case Jv:t="Cineon";break;case Kv:t="ACESFilmic";break;case $v:t="AgX";break;case e_:t="Neutral";break;case Qv:t="Custom";break;default:console.warn("THREE.WebGLProgram: Unsupported toneMapping:",e),t="Linear"}return"vec3 "+i+"( vec3 color ) { return "+t+"ToneMapping( color ); }"}const Oo=new N;function uE(){Ze.getLuminanceCoefficients(Oo);const i=Oo.x.toFixed(4),e=Oo.y.toFixed(4),t=Oo.z.toFixed(4);return["float luminance( const in vec3 rgb ) {",`	const vec3 weights = vec3( ${i}, ${e}, ${t} );`,"	return dot( weights, rgb );","}"].join(`
`)}function fE(i){return[i.extensionClipCullDistance?"#extension GL_ANGLE_clip_cull_distance : require":"",i.extensionMultiDraw?"#extension GL_ANGLE_multi_draw : require":""].filter(ha).join(`
`)}function hE(i){const e=[];for(const t in i){const n=i[t];n!==!1&&e.push("#define "+t+" "+n)}return e.join(`
`)}function dE(i,e){const t={},n=i.getProgramParameter(e,i.ACTIVE_ATTRIBUTES);for(let r=0;r<n;r++){const s=i.getActiveAttrib(e,r),a=s.name;let o=1;s.type===i.FLOAT_MAT2&&(o=2),s.type===i.FLOAT_MAT3&&(o=3),s.type===i.FLOAT_MAT4&&(o=4),t[a]={type:s.type,location:i.getAttribLocation(e,a),locationSize:o}}return t}function ha(i){return i!==""}function dp(i,e){const t=e.numSpotLightShadows+e.numSpotLightMaps-e.numSpotLightShadowsWithMaps;return i.replace(/NUM_DIR_LIGHTS/g,e.numDirLights).replace(/NUM_SPOT_LIGHTS/g,e.numSpotLights).replace(/NUM_SPOT_LIGHT_MAPS/g,e.numSpotLightMaps).replace(/NUM_SPOT_LIGHT_COORDS/g,t).replace(/NUM_RECT_AREA_LIGHTS/g,e.numRectAreaLights).replace(/NUM_POINT_LIGHTS/g,e.numPointLights).replace(/NUM_HEMI_LIGHTS/g,e.numHemiLights).replace(/NUM_DIR_LIGHT_SHADOWS/g,e.numDirLightShadows).replace(/NUM_SPOT_LIGHT_SHADOWS_WITH_MAPS/g,e.numSpotLightShadowsWithMaps).replace(/NUM_SPOT_LIGHT_SHADOWS/g,e.numSpotLightShadows).replace(/NUM_POINT_LIGHT_SHADOWS/g,e.numPointLightShadows)}function pp(i,e){return i.replace(/NUM_CLIPPING_PLANES/g,e.numClippingPlanes).replace(/UNION_CLIPPING_PLANES/g,e.numClippingPlanes-e.numClipIntersection)}const pE=/^[ \t]*#include +<([\w\d./]+)>/gm;function xu(i){return i.replace(pE,gE)}const mE=new Map;function gE(i,e){let t=ke[e];if(t===void 0){const n=mE.get(e);if(n!==void 0)t=ke[n],console.warn('THREE.WebGLRenderer: Shader chunk "%s" has been deprecated. Use "%s" instead.',e,n);else throw new Error("Can not resolve #include <"+e+">")}return xu(t)}const vE=/#pragma unroll_loop_start\s+for\s*\(\s*int\s+i\s*=\s*(\d+)\s*;\s*i\s*<\s*(\d+)\s*;\s*i\s*\+\+\s*\)\s*{([\s\S]+?)}\s+#pragma unroll_loop_end/g;function mp(i){return i.replace(vE,_E)}function _E(i,e,t,n){let r="";for(let s=parseInt(e);s<parseInt(t);s++)r+=n.replace(/\[\s*i\s*\]/g,"[ "+s+" ]").replace(/UNROLLED_LOOP_INDEX/g,s);return r}function gp(i){let e=`precision ${i.precision} float;
	precision ${i.precision} int;
	precision ${i.precision} sampler2D;
	precision ${i.precision} samplerCube;
	precision ${i.precision} sampler3D;
	precision ${i.precision} sampler2DArray;
	precision ${i.precision} sampler2DShadow;
	precision ${i.precision} samplerCubeShadow;
	precision ${i.precision} sampler2DArrayShadow;
	precision ${i.precision} isampler2D;
	precision ${i.precision} isampler3D;
	precision ${i.precision} isamplerCube;
	precision ${i.precision} isampler2DArray;
	precision ${i.precision} usampler2D;
	precision ${i.precision} usampler3D;
	precision ${i.precision} usamplerCube;
	precision ${i.precision} usampler2DArray;
	`;return i.precision==="highp"?e+=`
#define HIGH_PRECISION`:i.precision==="mediump"?e+=`
#define MEDIUM_PRECISION`:i.precision==="lowp"&&(e+=`
#define LOW_PRECISION`),e}function xE(i){let e="SHADOWMAP_TYPE_BASIC";return i.shadowMapType===xh?e="SHADOWMAP_TYPE_PCF":i.shadowMapType===Mh?e="SHADOWMAP_TYPE_PCF_SOFT":i.shadowMapType===hi&&(e="SHADOWMAP_TYPE_VSM"),e}function ME(i){let e="ENVMAP_TYPE_CUBE";if(i.envMap)switch(i.envMapMode){case kr:case zr:e="ENVMAP_TYPE_CUBE";break;case Ya:e="ENVMAP_TYPE_CUBE_UV";break}return e}function SE(i){let e="ENVMAP_MODE_REFLECTION";return i.envMap&&i.envMapMode===zr&&(e="ENVMAP_MODE_REFRACTION"),e}function EE(i){let e="ENVMAP_BLENDING_NONE";if(i.envMap)switch(i.combine){case Th:e="ENVMAP_BLENDING_MULTIPLY";break;case Yv:e="ENVMAP_BLENDING_MIX";break;case jv:e="ENVMAP_BLENDING_ADD";break}return e}function yE(i){const e=i.envMapCubeUVHeight;if(e===null)return null;const t=Math.log2(e)-2,n=1/e;return{texelWidth:1/(3*Math.max(Math.pow(2,t),112)),texelHeight:n,maxMip:t}}function TE(i,e,t,n){const r=i.getContext(),s=t.defines;let a=t.vertexShader,o=t.fragmentShader;const c=xE(t),l=ME(t),u=SE(t),f=EE(t),h=yE(t),d=fE(t),g=hE(s),v=r.createProgram();let m,p,T=t.glslVersion?"#version "+t.glslVersion+`
`:"";t.isRawShaderMaterial?(m=["#define SHADER_TYPE "+t.shaderType,"#define SHADER_NAME "+t.shaderName,g].filter(ha).join(`
`),m.length>0&&(m+=`
`),p=["#define SHADER_TYPE "+t.shaderType,"#define SHADER_NAME "+t.shaderName,g].filter(ha).join(`
`),p.length>0&&(p+=`
`)):(m=[gp(t),"#define SHADER_TYPE "+t.shaderType,"#define SHADER_NAME "+t.shaderName,g,t.extensionClipCullDistance?"#define USE_CLIP_DISTANCE":"",t.batching?"#define USE_BATCHING":"",t.batchingColor?"#define USE_BATCHING_COLOR":"",t.instancing?"#define USE_INSTANCING":"",t.instancingColor?"#define USE_INSTANCING_COLOR":"",t.instancingMorph?"#define USE_INSTANCING_MORPH":"",t.useFog&&t.fog?"#define USE_FOG":"",t.useFog&&t.fogExp2?"#define FOG_EXP2":"",t.map?"#define USE_MAP":"",t.envMap?"#define USE_ENVMAP":"",t.envMap?"#define "+u:"",t.lightMap?"#define USE_LIGHTMAP":"",t.aoMap?"#define USE_AOMAP":"",t.bumpMap?"#define USE_BUMPMAP":"",t.normalMap?"#define USE_NORMALMAP":"",t.normalMapObjectSpace?"#define USE_NORMALMAP_OBJECTSPACE":"",t.normalMapTangentSpace?"#define USE_NORMALMAP_TANGENTSPACE":"",t.displacementMap?"#define USE_DISPLACEMENTMAP":"",t.emissiveMap?"#define USE_EMISSIVEMAP":"",t.anisotropy?"#define USE_ANISOTROPY":"",t.anisotropyMap?"#define USE_ANISOTROPYMAP":"",t.clearcoatMap?"#define USE_CLEARCOATMAP":"",t.clearcoatRoughnessMap?"#define USE_CLEARCOAT_ROUGHNESSMAP":"",t.clearcoatNormalMap?"#define USE_CLEARCOAT_NORMALMAP":"",t.iridescenceMap?"#define USE_IRIDESCENCEMAP":"",t.iridescenceThicknessMap?"#define USE_IRIDESCENCE_THICKNESSMAP":"",t.specularMap?"#define USE_SPECULARMAP":"",t.specularColorMap?"#define USE_SPECULAR_COLORMAP":"",t.specularIntensityMap?"#define USE_SPECULAR_INTENSITYMAP":"",t.roughnessMap?"#define USE_ROUGHNESSMAP":"",t.metalnessMap?"#define USE_METALNESSMAP":"",t.alphaMap?"#define USE_ALPHAMAP":"",t.alphaHash?"#define USE_ALPHAHASH":"",t.transmission?"#define USE_TRANSMISSION":"",t.transmissionMap?"#define USE_TRANSMISSIONMAP":"",t.thicknessMap?"#define USE_THICKNESSMAP":"",t.sheenColorMap?"#define USE_SHEEN_COLORMAP":"",t.sheenRoughnessMap?"#define USE_SHEEN_ROUGHNESSMAP":"",t.mapUv?"#define MAP_UV "+t.mapUv:"",t.alphaMapUv?"#define ALPHAMAP_UV "+t.alphaMapUv:"",t.lightMapUv?"#define LIGHTMAP_UV "+t.lightMapUv:"",t.aoMapUv?"#define AOMAP_UV "+t.aoMapUv:"",t.emissiveMapUv?"#define EMISSIVEMAP_UV "+t.emissiveMapUv:"",t.bumpMapUv?"#define BUMPMAP_UV "+t.bumpMapUv:"",t.normalMapUv?"#define NORMALMAP_UV "+t.normalMapUv:"",t.displacementMapUv?"#define DISPLACEMENTMAP_UV "+t.displacementMapUv:"",t.metalnessMapUv?"#define METALNESSMAP_UV "+t.metalnessMapUv:"",t.roughnessMapUv?"#define ROUGHNESSMAP_UV "+t.roughnessMapUv:"",t.anisotropyMapUv?"#define ANISOTROPYMAP_UV "+t.anisotropyMapUv:"",t.clearcoatMapUv?"#define CLEARCOATMAP_UV "+t.clearcoatMapUv:"",t.clearcoatNormalMapUv?"#define CLEARCOAT_NORMALMAP_UV "+t.clearcoatNormalMapUv:"",t.clearcoatRoughnessMapUv?"#define CLEARCOAT_ROUGHNESSMAP_UV "+t.clearcoatRoughnessMapUv:"",t.iridescenceMapUv?"#define IRIDESCENCEMAP_UV "+t.iridescenceMapUv:"",t.iridescenceThicknessMapUv?"#define IRIDESCENCE_THICKNESSMAP_UV "+t.iridescenceThicknessMapUv:"",t.sheenColorMapUv?"#define SHEEN_COLORMAP_UV "+t.sheenColorMapUv:"",t.sheenRoughnessMapUv?"#define SHEEN_ROUGHNESSMAP_UV "+t.sheenRoughnessMapUv:"",t.specularMapUv?"#define SPECULARMAP_UV "+t.specularMapUv:"",t.specularColorMapUv?"#define SPECULAR_COLORMAP_UV "+t.specularColorMapUv:"",t.specularIntensityMapUv?"#define SPECULAR_INTENSITYMAP_UV "+t.specularIntensityMapUv:"",t.transmissionMapUv?"#define TRANSMISSIONMAP_UV "+t.transmissionMapUv:"",t.thicknessMapUv?"#define THICKNESSMAP_UV "+t.thicknessMapUv:"",t.vertexTangents&&t.flatShading===!1?"#define USE_TANGENT":"",t.vertexColors?"#define USE_COLOR":"",t.vertexAlphas?"#define USE_COLOR_ALPHA":"",t.vertexUv1s?"#define USE_UV1":"",t.vertexUv2s?"#define USE_UV2":"",t.vertexUv3s?"#define USE_UV3":"",t.pointsUvs?"#define USE_POINTS_UV":"",t.flatShading?"#define FLAT_SHADED":"",t.skinning?"#define USE_SKINNING":"",t.morphTargets?"#define USE_MORPHTARGETS":"",t.morphNormals&&t.flatShading===!1?"#define USE_MORPHNORMALS":"",t.morphColors?"#define USE_MORPHCOLORS":"",t.morphTargetsCount>0?"#define MORPHTARGETS_TEXTURE_STRIDE "+t.morphTextureStride:"",t.morphTargetsCount>0?"#define MORPHTARGETS_COUNT "+t.morphTargetsCount:"",t.doubleSided?"#define DOUBLE_SIDED":"",t.flipSided?"#define FLIP_SIDED":"",t.shadowMapEnabled?"#define USE_SHADOWMAP":"",t.shadowMapEnabled?"#define "+c:"",t.sizeAttenuation?"#define USE_SIZEATTENUATION":"",t.numLightProbes>0?"#define USE_LIGHT_PROBES":"",t.logarithmicDepthBuffer?"#define USE_LOGARITHMIC_DEPTH_BUFFER":"",t.reversedDepthBuffer?"#define USE_REVERSED_DEPTH_BUFFER":"","uniform mat4 modelMatrix;","uniform mat4 modelViewMatrix;","uniform mat4 projectionMatrix;","uniform mat4 viewMatrix;","uniform mat3 normalMatrix;","uniform vec3 cameraPosition;","uniform bool isOrthographic;","#ifdef USE_INSTANCING","	attribute mat4 instanceMatrix;","#endif","#ifdef USE_INSTANCING_COLOR","	attribute vec3 instanceColor;","#endif","#ifdef USE_INSTANCING_MORPH","	uniform sampler2D morphTexture;","#endif","attribute vec3 position;","attribute vec3 normal;","attribute vec2 uv;","#ifdef USE_UV1","	attribute vec2 uv1;","#endif","#ifdef USE_UV2","	attribute vec2 uv2;","#endif","#ifdef USE_UV3","	attribute vec2 uv3;","#endif","#ifdef USE_TANGENT","	attribute vec4 tangent;","#endif","#if defined( USE_COLOR_ALPHA )","	attribute vec4 color;","#elif defined( USE_COLOR )","	attribute vec3 color;","#endif","#ifdef USE_SKINNING","	attribute vec4 skinIndex;","	attribute vec4 skinWeight;","#endif",`
`].filter(ha).join(`
`),p=[gp(t),"#define SHADER_TYPE "+t.shaderType,"#define SHADER_NAME "+t.shaderName,g,t.useFog&&t.fog?"#define USE_FOG":"",t.useFog&&t.fogExp2?"#define FOG_EXP2":"",t.alphaToCoverage?"#define ALPHA_TO_COVERAGE":"",t.map?"#define USE_MAP":"",t.matcap?"#define USE_MATCAP":"",t.envMap?"#define USE_ENVMAP":"",t.envMap?"#define "+l:"",t.envMap?"#define "+u:"",t.envMap?"#define "+f:"",h?"#define CUBEUV_TEXEL_WIDTH "+h.texelWidth:"",h?"#define CUBEUV_TEXEL_HEIGHT "+h.texelHeight:"",h?"#define CUBEUV_MAX_MIP "+h.maxMip+".0":"",t.lightMap?"#define USE_LIGHTMAP":"",t.aoMap?"#define USE_AOMAP":"",t.bumpMap?"#define USE_BUMPMAP":"",t.normalMap?"#define USE_NORMALMAP":"",t.normalMapObjectSpace?"#define USE_NORMALMAP_OBJECTSPACE":"",t.normalMapTangentSpace?"#define USE_NORMALMAP_TANGENTSPACE":"",t.emissiveMap?"#define USE_EMISSIVEMAP":"",t.anisotropy?"#define USE_ANISOTROPY":"",t.anisotropyMap?"#define USE_ANISOTROPYMAP":"",t.clearcoat?"#define USE_CLEARCOAT":"",t.clearcoatMap?"#define USE_CLEARCOATMAP":"",t.clearcoatRoughnessMap?"#define USE_CLEARCOAT_ROUGHNESSMAP":"",t.clearcoatNormalMap?"#define USE_CLEARCOAT_NORMALMAP":"",t.dispersion?"#define USE_DISPERSION":"",t.iridescence?"#define USE_IRIDESCENCE":"",t.iridescenceMap?"#define USE_IRIDESCENCEMAP":"",t.iridescenceThicknessMap?"#define USE_IRIDESCENCE_THICKNESSMAP":"",t.specularMap?"#define USE_SPECULARMAP":"",t.specularColorMap?"#define USE_SPECULAR_COLORMAP":"",t.specularIntensityMap?"#define USE_SPECULAR_INTENSITYMAP":"",t.roughnessMap?"#define USE_ROUGHNESSMAP":"",t.metalnessMap?"#define USE_METALNESSMAP":"",t.alphaMap?"#define USE_ALPHAMAP":"",t.alphaTest?"#define USE_ALPHATEST":"",t.alphaHash?"#define USE_ALPHAHASH":"",t.sheen?"#define USE_SHEEN":"",t.sheenColorMap?"#define USE_SHEEN_COLORMAP":"",t.sheenRoughnessMap?"#define USE_SHEEN_ROUGHNESSMAP":"",t.transmission?"#define USE_TRANSMISSION":"",t.transmissionMap?"#define USE_TRANSMISSIONMAP":"",t.thicknessMap?"#define USE_THICKNESSMAP":"",t.vertexTangents&&t.flatShading===!1?"#define USE_TANGENT":"",t.vertexColors||t.instancingColor||t.batchingColor?"#define USE_COLOR":"",t.vertexAlphas?"#define USE_COLOR_ALPHA":"",t.vertexUv1s?"#define USE_UV1":"",t.vertexUv2s?"#define USE_UV2":"",t.vertexUv3s?"#define USE_UV3":"",t.pointsUvs?"#define USE_POINTS_UV":"",t.gradientMap?"#define USE_GRADIENTMAP":"",t.flatShading?"#define FLAT_SHADED":"",t.doubleSided?"#define DOUBLE_SIDED":"",t.flipSided?"#define FLIP_SIDED":"",t.shadowMapEnabled?"#define USE_SHADOWMAP":"",t.shadowMapEnabled?"#define "+c:"",t.premultipliedAlpha?"#define PREMULTIPLIED_ALPHA":"",t.numLightProbes>0?"#define USE_LIGHT_PROBES":"",t.decodeVideoTexture?"#define DECODE_VIDEO_TEXTURE":"",t.decodeVideoTextureEmissive?"#define DECODE_VIDEO_TEXTURE_EMISSIVE":"",t.logarithmicDepthBuffer?"#define USE_LOGARITHMIC_DEPTH_BUFFER":"",t.reversedDepthBuffer?"#define USE_REVERSED_DEPTH_BUFFER":"","uniform mat4 viewMatrix;","uniform vec3 cameraPosition;","uniform bool isOrthographic;",t.toneMapping!==Ui?"#define TONE_MAPPING":"",t.toneMapping!==Ui?ke.tonemapping_pars_fragment:"",t.toneMapping!==Ui?cE("toneMapping",t.toneMapping):"",t.dithering?"#define DITHERING":"",t.opaque?"#define OPAQUE":"",ke.colorspace_pars_fragment,lE("linearToOutputTexel",t.outputColorSpace),uE(),t.useDepthPacking?"#define DEPTH_PACKING "+t.depthPacking:"",`
`].filter(ha).join(`
`)),a=xu(a),a=dp(a,t),a=pp(a,t),o=xu(o),o=dp(o,t),o=pp(o,t),a=mp(a),o=mp(o),t.isRawShaderMaterial!==!0&&(T=`#version 300 es
`,m=[d,"#define attribute in","#define varying out","#define texture2D texture"].join(`
`)+`
`+m,p=["#define varying in",t.glslVersion===Gh?"":"layout(location = 0) out highp vec4 pc_fragColor;",t.glslVersion===Gh?"":"#define gl_FragColor pc_fragColor","#define gl_FragDepthEXT gl_FragDepth","#define texture2D texture","#define textureCube texture","#define texture2DProj textureProj","#define texture2DLodEXT textureLod","#define texture2DProjLodEXT textureProjLod","#define textureCubeLodEXT textureLod","#define texture2DGradEXT textureGrad","#define texture2DProjGradEXT textureProjGrad","#define textureCubeGradEXT textureGrad"].join(`
`)+`
`+p);const S=T+m+a,x=T+p+o,w=up(r,r.VERTEX_SHADER,S),A=up(r,r.FRAGMENT_SHADER,x);r.attachShader(v,w),r.attachShader(v,A),t.index0AttributeName!==void 0?r.bindAttribLocation(v,0,t.index0AttributeName):t.morphTargets===!0&&r.bindAttribLocation(v,0,"position"),r.linkProgram(v);function R(P){if(i.debug.checkShaderErrors){const G=r.getProgramInfoLog(v)||"",U=r.getShaderInfoLog(w)||"",k=r.getShaderInfoLog(A)||"",W=G.trim(),X=U.trim(),$=k.trim();let Z=!0,oe=!0;if(r.getProgramParameter(v,r.LINK_STATUS)===!1)if(Z=!1,typeof i.debug.onShaderError=="function")i.debug.onShaderError(r,v,w,A);else{const de=hp(r,w,"vertex"),ye=hp(r,A,"fragment");console.error("THREE.WebGLProgram: Shader Error "+r.getError()+" - VALIDATE_STATUS "+r.getProgramParameter(v,r.VALIDATE_STATUS)+`

Material Name: `+P.name+`
Material Type: `+P.type+`

Program Info Log: `+W+`
`+de+`
`+ye)}else W!==""?console.warn("THREE.WebGLProgram: Program Info Log:",W):(X===""||$==="")&&(oe=!1);oe&&(P.diagnostics={runnable:Z,programLog:W,vertexShader:{log:X,prefix:m},fragmentShader:{log:$,prefix:p}})}r.deleteShader(w),r.deleteShader(A),L=new Uo(r,v),E=dE(r,v)}let L;this.getUniforms=function(){return L===void 0&&R(this),L};let E;this.getAttributes=function(){return E===void 0&&R(this),E};let y=t.rendererExtensionParallelShaderCompile===!1;return this.isReady=function(){return y===!1&&(y=r.getProgramParameter(v,rE)),y},this.destroy=function(){n.releaseStatesOfProgram(this),r.deleteProgram(v),this.program=void 0},this.type=t.shaderType,this.name=t.shaderName,this.id=sE++,this.cacheKey=e,this.usedTimes=1,this.program=v,this.vertexShader=w,this.fragmentShader=A,this}let AE=0;class bE{constructor(){this.shaderCache=new Map,this.materialCache=new Map}update(e){const t=e.vertexShader,n=e.fragmentShader,r=this._getShaderStage(t),s=this._getShaderStage(n),a=this._getShaderCacheForMaterial(e);return a.has(r)===!1&&(a.add(r),r.usedTimes++),a.has(s)===!1&&(a.add(s),s.usedTimes++),this}remove(e){const t=this.materialCache.get(e);for(const n of t)n.usedTimes--,n.usedTimes===0&&this.shaderCache.delete(n.code);return this.materialCache.delete(e),this}getVertexShaderID(e){return this._getShaderStage(e.vertexShader).id}getFragmentShaderID(e){return this._getShaderStage(e.fragmentShader).id}dispose(){this.shaderCache.clear(),this.materialCache.clear()}_getShaderCacheForMaterial(e){const t=this.materialCache;let n=t.get(e);return n===void 0&&(n=new Set,t.set(e,n)),n}_getShaderStage(e){const t=this.shaderCache;let n=t.get(e);return n===void 0&&(n=new wE(e),t.set(e,n)),n}}class wE{constructor(e){this.id=AE++,this.code=e,this.usedTimes=0}}function RE(i,e,t,n,r,s,a){const o=new Qh,c=new bE,l=new Set,u=[],f=r.logarithmicDepthBuffer,h=r.vertexTextures;let d=r.precision;const g={MeshDepthMaterial:"depth",MeshDistanceMaterial:"distanceRGBA",MeshNormalMaterial:"normal",MeshBasicMaterial:"basic",MeshLambertMaterial:"lambert",MeshPhongMaterial:"phong",MeshToonMaterial:"toon",MeshStandardMaterial:"physical",MeshPhysicalMaterial:"physical",MeshMatcapMaterial:"matcap",LineBasicMaterial:"basic",LineDashedMaterial:"dashed",PointsMaterial:"points",ShadowMaterial:"shadow",SpriteMaterial:"sprite"};function v(E){return l.add(E),E===0?"uv":`uv${E}`}function m(E,y,P,G,U){const k=G.fog,W=U.geometry,X=E.isMeshStandardMaterial?G.environment:null,$=(E.isMeshStandardMaterial?t:e).get(E.envMap||X),Z=$&&$.mapping===Ya?$.image.height:null,oe=g[E.type];E.precision!==null&&(d=r.getMaxPrecision(E.precision),d!==E.precision&&console.warn("THREE.WebGLProgram.getParameters:",E.precision,"not supported, using",d,"instead."));const de=W.morphAttributes.position||W.morphAttributes.normal||W.morphAttributes.color,ye=de!==void 0?de.length:0;let Ue=0;W.morphAttributes.position!==void 0&&(Ue=1),W.morphAttributes.normal!==void 0&&(Ue=2),W.morphAttributes.color!==void 0&&(Ue=3);let nt,ct,Ve,q;if(oe){const $e=ti[oe];nt=$e.vertexShader,ct=$e.fragmentShader}else nt=E.vertexShader,ct=E.fragmentShader,c.update(E),Ve=c.getVertexShaderID(E),q=c.getFragmentShaderID(E);const K=i.getRenderTarget(),ge=i.state.buffers.depth.getReversed(),Ce=U.isInstancedMesh===!0,Me=U.isBatchedMesh===!0,Ge=!!E.map,Tt=!!E.matcap,I=!!$,it=!!E.aoMap,De=!!E.lightMap,be=!!E.bumpMap,ve=!!E.normalMap,ot=!!E.displacementMap,_e=!!E.emissiveMap,Oe=!!E.metalnessMap,vt=!!E.roughnessMap,dt=E.anisotropy>0,b=E.clearcoat>0,_=E.dispersion>0,z=E.iridescence>0,C=E.sheen>0,H=E.transmission>0,B=dt&&!!E.anisotropyMap,ee=b&&!!E.clearcoatMap,j=b&&!!E.clearcoatNormalMap,ae=b&&!!E.clearcoatRoughnessMap,ue=z&&!!E.iridescenceMap,Q=z&&!!E.iridescenceThicknessMap,fe=C&&!!E.sheenColorMap,we=C&&!!E.sheenRoughnessMap,Ee=!!E.specularMap,le=!!E.specularColorMap,Le=!!E.specularIntensityMap,D=H&&!!E.transmissionMap,ne=H&&!!E.thicknessMap,se=!!E.gradientMap,pe=!!E.alphaMap,te=E.alphaTest>0,J=!!E.alphaHash,Se=!!E.extensions;let Ne=Ui;E.toneMapped&&(K===null||K.isXRRenderTarget===!0)&&(Ne=i.toneMapping);const ut={shaderID:oe,shaderType:E.type,shaderName:E.name,vertexShader:nt,fragmentShader:ct,defines:E.defines,customVertexShaderID:Ve,customFragmentShaderID:q,isRawShaderMaterial:E.isRawShaderMaterial===!0,glslVersion:E.glslVersion,precision:d,batching:Me,batchingColor:Me&&U._colorsTexture!==null,instancing:Ce,instancingColor:Ce&&U.instanceColor!==null,instancingMorph:Ce&&U.morphTexture!==null,supportsVertexTextures:h,outputColorSpace:K===null?i.outputColorSpace:K.isXRRenderTarget===!0?K.texture.colorSpace:Jt,alphaToCoverage:!!E.alphaToCoverage,map:Ge,matcap:Tt,envMap:I,envMapMode:I&&$.mapping,envMapCubeUVHeight:Z,aoMap:it,lightMap:De,bumpMap:be,normalMap:ve,displacementMap:h&&ot,emissiveMap:_e,normalMapObjectSpace:ve&&E.normalMapType===a_,normalMapTangentSpace:ve&&E.normalMapType===kh,metalnessMap:Oe,roughnessMap:vt,anisotropy:dt,anisotropyMap:B,clearcoat:b,clearcoatMap:ee,clearcoatNormalMap:j,clearcoatRoughnessMap:ae,dispersion:_,iridescence:z,iridescenceMap:ue,iridescenceThicknessMap:Q,sheen:C,sheenColorMap:fe,sheenRoughnessMap:we,specularMap:Ee,specularColorMap:le,specularIntensityMap:Le,transmission:H,transmissionMap:D,thicknessMap:ne,gradientMap:se,opaque:E.transparent===!1&&E.blending===Fr&&E.alphaToCoverage===!1,alphaMap:pe,alphaTest:te,alphaHash:J,combine:E.combine,mapUv:Ge&&v(E.map.channel),aoMapUv:it&&v(E.aoMap.channel),lightMapUv:De&&v(E.lightMap.channel),bumpMapUv:be&&v(E.bumpMap.channel),normalMapUv:ve&&v(E.normalMap.channel),displacementMapUv:ot&&v(E.displacementMap.channel),emissiveMapUv:_e&&v(E.emissiveMap.channel),metalnessMapUv:Oe&&v(E.metalnessMap.channel),roughnessMapUv:vt&&v(E.roughnessMap.channel),anisotropyMapUv:B&&v(E.anisotropyMap.channel),clearcoatMapUv:ee&&v(E.clearcoatMap.channel),clearcoatNormalMapUv:j&&v(E.clearcoatNormalMap.channel),clearcoatRoughnessMapUv:ae&&v(E.clearcoatRoughnessMap.channel),iridescenceMapUv:ue&&v(E.iridescenceMap.channel),iridescenceThicknessMapUv:Q&&v(E.iridescenceThicknessMap.channel),sheenColorMapUv:fe&&v(E.sheenColorMap.channel),sheenRoughnessMapUv:we&&v(E.sheenRoughnessMap.channel),specularMapUv:Ee&&v(E.specularMap.channel),specularColorMapUv:le&&v(E.specularColorMap.channel),specularIntensityMapUv:Le&&v(E.specularIntensityMap.channel),transmissionMapUv:D&&v(E.transmissionMap.channel),thicknessMapUv:ne&&v(E.thicknessMap.channel),alphaMapUv:pe&&v(E.alphaMap.channel),vertexTangents:!!W.attributes.tangent&&(ve||dt),vertexColors:E.vertexColors,vertexAlphas:E.vertexColors===!0&&!!W.attributes.color&&W.attributes.color.itemSize===4,pointsUvs:U.isPoints===!0&&!!W.attributes.uv&&(Ge||pe),fog:!!k,useFog:E.fog===!0,fogExp2:!!k&&k.isFogExp2,flatShading:E.flatShading===!0&&E.wireframe===!1,sizeAttenuation:E.sizeAttenuation===!0,logarithmicDepthBuffer:f,reversedDepthBuffer:ge,skinning:U.isSkinnedMesh===!0,morphTargets:W.morphAttributes.position!==void 0,morphNormals:W.morphAttributes.normal!==void 0,morphColors:W.morphAttributes.color!==void 0,morphTargetsCount:ye,morphTextureStride:Ue,numDirLights:y.directional.length,numPointLights:y.point.length,numSpotLights:y.spot.length,numSpotLightMaps:y.spotLightMap.length,numRectAreaLights:y.rectArea.length,numHemiLights:y.hemi.length,numDirLightShadows:y.directionalShadowMap.length,numPointLightShadows:y.pointShadowMap.length,numSpotLightShadows:y.spotShadowMap.length,numSpotLightShadowsWithMaps:y.numSpotLightShadowsWithMaps,numLightProbes:y.numLightProbes,numClippingPlanes:a.numPlanes,numClipIntersection:a.numIntersection,dithering:E.dithering,shadowMapEnabled:i.shadowMap.enabled&&P.length>0,shadowMapType:i.shadowMap.type,toneMapping:Ne,decodeVideoTexture:Ge&&E.map.isVideoTexture===!0&&Ze.getTransfer(E.map.colorSpace)===rt,decodeVideoTextureEmissive:_e&&E.emissiveMap.isVideoTexture===!0&&Ze.getTransfer(E.emissiveMap.colorSpace)===rt,premultipliedAlpha:E.premultipliedAlpha,doubleSided:E.side===Zn,flipSided:E.side===rn,useDepthPacking:E.depthPacking>=0,depthPacking:E.depthPacking||0,index0AttributeName:E.index0AttributeName,extensionClipCullDistance:Se&&E.extensions.clipCullDistance===!0&&n.has("WEBGL_clip_cull_distance"),extensionMultiDraw:(Se&&E.extensions.multiDraw===!0||Me)&&n.has("WEBGL_multi_draw"),rendererExtensionParallelShaderCompile:n.has("KHR_parallel_shader_compile"),customProgramCacheKey:E.customProgramCacheKey()};return ut.vertexUv1s=l.has(1),ut.vertexUv2s=l.has(2),ut.vertexUv3s=l.has(3),l.clear(),ut}function p(E){const y=[];if(E.shaderID?y.push(E.shaderID):(y.push(E.customVertexShaderID),y.push(E.customFragmentShaderID)),E.defines!==void 0)for(const P in E.defines)y.push(P),y.push(E.defines[P]);return E.isRawShaderMaterial===!1&&(T(y,E),S(y,E),y.push(i.outputColorSpace)),y.push(E.customProgramCacheKey),y.join()}function T(E,y){E.push(y.precision),E.push(y.outputColorSpace),E.push(y.envMapMode),E.push(y.envMapCubeUVHeight),E.push(y.mapUv),E.push(y.alphaMapUv),E.push(y.lightMapUv),E.push(y.aoMapUv),E.push(y.bumpMapUv),E.push(y.normalMapUv),E.push(y.displacementMapUv),E.push(y.emissiveMapUv),E.push(y.metalnessMapUv),E.push(y.roughnessMapUv),E.push(y.anisotropyMapUv),E.push(y.clearcoatMapUv),E.push(y.clearcoatNormalMapUv),E.push(y.clearcoatRoughnessMapUv),E.push(y.iridescenceMapUv),E.push(y.iridescenceThicknessMapUv),E.push(y.sheenColorMapUv),E.push(y.sheenRoughnessMapUv),E.push(y.specularMapUv),E.push(y.specularColorMapUv),E.push(y.specularIntensityMapUv),E.push(y.transmissionMapUv),E.push(y.thicknessMapUv),E.push(y.combine),E.push(y.fogExp2),E.push(y.sizeAttenuation),E.push(y.morphTargetsCount),E.push(y.morphAttributeCount),E.push(y.numDirLights),E.push(y.numPointLights),E.push(y.numSpotLights),E.push(y.numSpotLightMaps),E.push(y.numHemiLights),E.push(y.numRectAreaLights),E.push(y.numDirLightShadows),E.push(y.numPointLightShadows),E.push(y.numSpotLightShadows),E.push(y.numSpotLightShadowsWithMaps),E.push(y.numLightProbes),E.push(y.shadowMapType),E.push(y.toneMapping),E.push(y.numClippingPlanes),E.push(y.numClipIntersection),E.push(y.depthPacking)}function S(E,y){o.disableAll(),y.supportsVertexTextures&&o.enable(0),y.instancing&&o.enable(1),y.instancingColor&&o.enable(2),y.instancingMorph&&o.enable(3),y.matcap&&o.enable(4),y.envMap&&o.enable(5),y.normalMapObjectSpace&&o.enable(6),y.normalMapTangentSpace&&o.enable(7),y.clearcoat&&o.enable(8),y.iridescence&&o.enable(9),y.alphaTest&&o.enable(10),y.vertexColors&&o.enable(11),y.vertexAlphas&&o.enable(12),y.vertexUv1s&&o.enable(13),y.vertexUv2s&&o.enable(14),y.vertexUv3s&&o.enable(15),y.vertexTangents&&o.enable(16),y.anisotropy&&o.enable(17),y.alphaHash&&o.enable(18),y.batching&&o.enable(19),y.dispersion&&o.enable(20),y.batchingColor&&o.enable(21),y.gradientMap&&o.enable(22),E.push(o.mask),o.disableAll(),y.fog&&o.enable(0),y.useFog&&o.enable(1),y.flatShading&&o.enable(2),y.logarithmicDepthBuffer&&o.enable(3),y.reversedDepthBuffer&&o.enable(4),y.skinning&&o.enable(5),y.morphTargets&&o.enable(6),y.morphNormals&&o.enable(7),y.morphColors&&o.enable(8),y.premultipliedAlpha&&o.enable(9),y.shadowMapEnabled&&o.enable(10),y.doubleSided&&o.enable(11),y.flipSided&&o.enable(12),y.useDepthPacking&&o.enable(13),y.dithering&&o.enable(14),y.transmission&&o.enable(15),y.sheen&&o.enable(16),y.opaque&&o.enable(17),y.pointsUvs&&o.enable(18),y.decodeVideoTexture&&o.enable(19),y.decodeVideoTextureEmissive&&o.enable(20),y.alphaToCoverage&&o.enable(21),E.push(o.mask)}function x(E){const y=g[E.type];let P;if(y){const G=ti[y];P=K_.clone(G.uniforms)}else P=E.uniforms;return P}function w(E,y){let P;for(let G=0,U=u.length;G<U;G++){const k=u[G];if(k.cacheKey===y){P=k,++P.usedTimes;break}}return P===void 0&&(P=new TE(i,y,E,s),u.push(P)),P}function A(E){if(--E.usedTimes===0){const y=u.indexOf(E);u[y]=u[u.length-1],u.pop(),E.destroy()}}function R(E){c.remove(E)}function L(){c.dispose()}return{getParameters:m,getProgramCacheKey:p,getUniforms:x,acquireProgram:w,releaseProgram:A,releaseShaderCache:R,programs:u,dispose:L}}function CE(){let i=new WeakMap;function e(a){return i.has(a)}function t(a){let o=i.get(a);return o===void 0&&(o={},i.set(a,o)),o}function n(a){i.delete(a)}function r(a,o,c){i.get(a)[o]=c}function s(){i=new WeakMap}return{has:e,get:t,remove:n,update:r,dispose:s}}function IE(i,e){return i.groupOrder!==e.groupOrder?i.groupOrder-e.groupOrder:i.renderOrder!==e.renderOrder?i.renderOrder-e.renderOrder:i.material.id!==e.material.id?i.material.id-e.material.id:i.z!==e.z?i.z-e.z:i.id-e.id}function vp(i,e){return i.groupOrder!==e.groupOrder?i.groupOrder-e.groupOrder:i.renderOrder!==e.renderOrder?i.renderOrder-e.renderOrder:i.z!==e.z?e.z-i.z:i.id-e.id}function _p(){const i=[];let e=0;const t=[],n=[],r=[];function s(){e=0,t.length=0,n.length=0,r.length=0}function a(f,h,d,g,v,m){let p=i[e];return p===void 0?(p={id:f.id,object:f,geometry:h,material:d,groupOrder:g,renderOrder:f.renderOrder,z:v,group:m},i[e]=p):(p.id=f.id,p.object=f,p.geometry=h,p.material=d,p.groupOrder=g,p.renderOrder=f.renderOrder,p.z=v,p.group=m),e++,p}function o(f,h,d,g,v,m){const p=a(f,h,d,g,v,m);d.transmission>0?n.push(p):d.transparent===!0?r.push(p):t.push(p)}function c(f,h,d,g,v,m){const p=a(f,h,d,g,v,m);d.transmission>0?n.unshift(p):d.transparent===!0?r.unshift(p):t.unshift(p)}function l(f,h){t.length>1&&t.sort(f||IE),n.length>1&&n.sort(h||vp),r.length>1&&r.sort(h||vp)}function u(){for(let f=e,h=i.length;f<h;f++){const d=i[f];if(d.id===null)break;d.id=null,d.object=null,d.geometry=null,d.material=null,d.group=null}}return{opaque:t,transmissive:n,transparent:r,init:s,push:o,unshift:c,finish:u,sort:l}}function PE(){let i=new WeakMap;function e(n,r){const s=i.get(n);let a;return s===void 0?(a=new _p,i.set(n,[a])):r>=s.length?(a=new _p,s.push(a)):a=s[r],a}function t(){i=new WeakMap}return{get:e,dispose:t}}function DE(){const i={};return{get:function(e){if(i[e.id]!==void 0)return i[e.id];let t;switch(e.type){case"DirectionalLight":t={direction:new N,color:new Pe};break;case"SpotLight":t={position:new N,direction:new N,color:new Pe,distance:0,coneCos:0,penumbraCos:0,decay:0};break;case"PointLight":t={position:new N,color:new Pe,distance:0,decay:0};break;case"HemisphereLight":t={direction:new N,skyColor:new Pe,groundColor:new Pe};break;case"RectAreaLight":t={color:new Pe,position:new N,halfWidth:new N,halfHeight:new N};break}return i[e.id]=t,t}}}function LE(){const i={};return{get:function(e){if(i[e.id]!==void 0)return i[e.id];let t;switch(e.type){case"DirectionalLight":t={shadowIntensity:1,shadowBias:0,shadowNormalBias:0,shadowRadius:1,shadowMapSize:new Xe};break;case"SpotLight":t={shadowIntensity:1,shadowBias:0,shadowNormalBias:0,shadowRadius:1,shadowMapSize:new Xe};break;case"PointLight":t={shadowIntensity:1,shadowBias:0,shadowNormalBias:0,shadowRadius:1,shadowMapSize:new Xe,shadowCameraNear:1,shadowCameraFar:1e3};break}return i[e.id]=t,t}}}let NE=0;function UE(i,e){return(e.castShadow?2:0)-(i.castShadow?2:0)+(e.map?1:0)-(i.map?1:0)}function OE(i){const e=new DE,t=LE(),n={version:0,hash:{directionalLength:-1,pointLength:-1,spotLength:-1,rectAreaLength:-1,hemiLength:-1,numDirectionalShadows:-1,numPointShadows:-1,numSpotShadows:-1,numSpotMaps:-1,numLightProbes:-1},ambient:[0,0,0],probe:[],directional:[],directionalShadow:[],directionalShadowMap:[],directionalShadowMatrix:[],spot:[],spotLightMap:[],spotShadow:[],spotShadowMap:[],spotLightMatrix:[],rectArea:[],rectAreaLTC1:null,rectAreaLTC2:null,point:[],pointShadow:[],pointShadowMap:[],pointShadowMatrix:[],hemi:[],numSpotLightShadowsWithMaps:0,numLightProbes:0};for(let l=0;l<9;l++)n.probe.push(new N);const r=new N,s=new Be,a=new Be;function o(l){let u=0,f=0,h=0;for(let E=0;E<9;E++)n.probe[E].set(0,0,0);let d=0,g=0,v=0,m=0,p=0,T=0,S=0,x=0,w=0,A=0,R=0;l.sort(UE);for(let E=0,y=l.length;E<y;E++){const P=l[E],G=P.color,U=P.intensity,k=P.distance,W=P.shadow&&P.shadow.map?P.shadow.map.texture:null;if(P.isAmbientLight)u+=G.r*U,f+=G.g*U,h+=G.b*U;else if(P.isLightProbe){for(let X=0;X<9;X++)n.probe[X].addScaledVector(P.sh.coefficients[X],U);R++}else if(P.isDirectionalLight){const X=e.get(P);if(X.color.copy(P.color).multiplyScalar(P.intensity),P.castShadow){const $=P.shadow,Z=t.get(P);Z.shadowIntensity=$.intensity,Z.shadowBias=$.bias,Z.shadowNormalBias=$.normalBias,Z.shadowRadius=$.radius,Z.shadowMapSize=$.mapSize,n.directionalShadow[d]=Z,n.directionalShadowMap[d]=W,n.directionalShadowMatrix[d]=P.shadow.matrix,T++}n.directional[d]=X,d++}else if(P.isSpotLight){const X=e.get(P);X.position.setFromMatrixPosition(P.matrixWorld),X.color.copy(G).multiplyScalar(U),X.distance=k,X.coneCos=Math.cos(P.angle),X.penumbraCos=Math.cos(P.angle*(1-P.penumbra)),X.decay=P.decay,n.spot[v]=X;const $=P.shadow;if(P.map&&(n.spotLightMap[w]=P.map,w++,$.updateMatrices(P),P.castShadow&&A++),n.spotLightMatrix[v]=$.matrix,P.castShadow){const Z=t.get(P);Z.shadowIntensity=$.intensity,Z.shadowBias=$.bias,Z.shadowNormalBias=$.normalBias,Z.shadowRadius=$.radius,Z.shadowMapSize=$.mapSize,n.spotShadow[v]=Z,n.spotShadowMap[v]=W,x++}v++}else if(P.isRectAreaLight){const X=e.get(P);X.color.copy(G).multiplyScalar(U),X.halfWidth.set(P.width*.5,0,0),X.halfHeight.set(0,P.height*.5,0),n.rectArea[m]=X,m++}else if(P.isPointLight){const X=e.get(P);if(X.color.copy(P.color).multiplyScalar(P.intensity),X.distance=P.distance,X.decay=P.decay,P.castShadow){const $=P.shadow,Z=t.get(P);Z.shadowIntensity=$.intensity,Z.shadowBias=$.bias,Z.shadowNormalBias=$.normalBias,Z.shadowRadius=$.radius,Z.shadowMapSize=$.mapSize,Z.shadowCameraNear=$.camera.near,Z.shadowCameraFar=$.camera.far,n.pointShadow[g]=Z,n.pointShadowMap[g]=W,n.pointShadowMatrix[g]=P.shadow.matrix,S++}n.point[g]=X,g++}else if(P.isHemisphereLight){const X=e.get(P);X.skyColor.copy(P.color).multiplyScalar(U),X.groundColor.copy(P.groundColor).multiplyScalar(U),n.hemi[p]=X,p++}}m>0&&(i.has("OES_texture_float_linear")===!0?(n.rectAreaLTC1=ce.LTC_FLOAT_1,n.rectAreaLTC2=ce.LTC_FLOAT_2):(n.rectAreaLTC1=ce.LTC_HALF_1,n.rectAreaLTC2=ce.LTC_HALF_2)),n.ambient[0]=u,n.ambient[1]=f,n.ambient[2]=h;const L=n.hash;(L.directionalLength!==d||L.pointLength!==g||L.spotLength!==v||L.rectAreaLength!==m||L.hemiLength!==p||L.numDirectionalShadows!==T||L.numPointShadows!==S||L.numSpotShadows!==x||L.numSpotMaps!==w||L.numLightProbes!==R)&&(n.directional.length=d,n.spot.length=v,n.rectArea.length=m,n.point.length=g,n.hemi.length=p,n.directionalShadow.length=T,n.directionalShadowMap.length=T,n.pointShadow.length=S,n.pointShadowMap.length=S,n.spotShadow.length=x,n.spotShadowMap.length=x,n.directionalShadowMatrix.length=T,n.pointShadowMatrix.length=S,n.spotLightMatrix.length=x+w-A,n.spotLightMap.length=w,n.numSpotLightShadowsWithMaps=A,n.numLightProbes=R,L.directionalLength=d,L.pointLength=g,L.spotLength=v,L.rectAreaLength=m,L.hemiLength=p,L.numDirectionalShadows=T,L.numPointShadows=S,L.numSpotShadows=x,L.numSpotMaps=w,L.numLightProbes=R,n.version=NE++)}function c(l,u){let f=0,h=0,d=0,g=0,v=0;const m=u.matrixWorldInverse;for(let p=0,T=l.length;p<T;p++){const S=l[p];if(S.isDirectionalLight){const x=n.directional[f];x.direction.setFromMatrixPosition(S.matrixWorld),r.setFromMatrixPosition(S.target.matrixWorld),x.direction.sub(r),x.direction.transformDirection(m),f++}else if(S.isSpotLight){const x=n.spot[d];x.position.setFromMatrixPosition(S.matrixWorld),x.position.applyMatrix4(m),x.direction.setFromMatrixPosition(S.matrixWorld),r.setFromMatrixPosition(S.target.matrixWorld),x.direction.sub(r),x.direction.transformDirection(m),d++}else if(S.isRectAreaLight){const x=n.rectArea[g];x.position.setFromMatrixPosition(S.matrixWorld),x.position.applyMatrix4(m),a.identity(),s.copy(S.matrixWorld),s.premultiply(m),a.extractRotation(s),x.halfWidth.set(S.width*.5,0,0),x.halfHeight.set(0,S.height*.5,0),x.halfWidth.applyMatrix4(a),x.halfHeight.applyMatrix4(a),g++}else if(S.isPointLight){const x=n.point[h];x.position.setFromMatrixPosition(S.matrixWorld),x.position.applyMatrix4(m),h++}else if(S.isHemisphereLight){const x=n.hemi[v];x.direction.setFromMatrixPosition(S.matrixWorld),x.direction.transformDirection(m),v++}}}return{setup:o,setupView:c,state:n}}function xp(i){const e=new OE(i),t=[],n=[];function r(u){l.camera=u,t.length=0,n.length=0}function s(u){t.push(u)}function a(u){n.push(u)}function o(){e.setup(t)}function c(u){e.setupView(t,u)}const l={lightsArray:t,shadowsArray:n,camera:null,lights:e,transmissionRenderTarget:{}};return{init:r,state:l,setupLights:o,setupLightsView:c,pushLight:s,pushShadow:a}}function FE(i){let e=new WeakMap;function t(r,s=0){const a=e.get(r);let o;return a===void 0?(o=new xp(i),e.set(r,[o])):s>=a.length?(o=new xp(i),a.push(o)):o=a[s],o}function n(){e=new WeakMap}return{get:t,dispose:n}}const BE=`void main() {
	gl_Position = vec4( position, 1.0 );
}`,kE=`uniform sampler2D shadow_pass;
uniform vec2 resolution;
uniform float radius;
#include <packing>
void main() {
	const float samples = float( VSM_SAMPLES );
	float mean = 0.0;
	float squared_mean = 0.0;
	float uvStride = samples <= 1.0 ? 0.0 : 2.0 / ( samples - 1.0 );
	float uvStart = samples <= 1.0 ? 0.0 : - 1.0;
	for ( float i = 0.0; i < samples; i ++ ) {
		float uvOffset = uvStart + i * uvStride;
		#ifdef HORIZONTAL_PASS
			vec2 distribution = unpackRGBATo2Half( texture2D( shadow_pass, ( gl_FragCoord.xy + vec2( uvOffset, 0.0 ) * radius ) / resolution ) );
			mean += distribution.x;
			squared_mean += distribution.y * distribution.y + distribution.x * distribution.x;
		#else
			float depth = unpackRGBAToDepth( texture2D( shadow_pass, ( gl_FragCoord.xy + vec2( 0.0, uvOffset ) * radius ) / resolution ) );
			mean += depth;
			squared_mean += depth * depth;
		#endif
	}
	mean = mean / samples;
	squared_mean = squared_mean / samples;
	float std_dev = sqrt( squared_mean - mean * mean );
	gl_FragColor = pack2HalfToRGBA( vec2( mean, std_dev ) );
}`;function zE(i,e,t){let n=new nu;const r=new Xe,s=new Xe,a=new Qe,o=new v0({depthPacking:s_}),c=new _0,l={},u=t.maxTextureSize,f={[di]:rn,[rn]:di,[Zn]:Zn},h=new Wi({defines:{VSM_SAMPLES:8},uniforms:{shadow_pass:{value:null},resolution:{value:new Xe},radius:{value:4}},vertexShader:BE,fragmentShader:kE}),d=h.clone();d.defines.HORIZONTAL_PASS=1;const g=new $n;g.setAttribute("position",new Kt(new Float32Array([-1,-1,.5,3,-1,.5,-1,3,.5]),3));const v=new sn(g,h),m=this;this.enabled=!1,this.autoUpdate=!0,this.needsUpdate=!1,this.type=xh;let p=this.type;this.render=function(A,R,L){if(m.enabled===!1||m.autoUpdate===!1&&m.needsUpdate===!1||A.length===0)return;const E=i.getRenderTarget(),y=i.getActiveCubeFace(),P=i.getActiveMipmapLevel(),G=i.state;G.setBlending(Ni),G.buffers.depth.getReversed()===!0?G.buffers.color.setClear(0,0,0,0):G.buffers.color.setClear(1,1,1,1),G.buffers.depth.setTest(!0),G.setScissorTest(!1);const U=p!==hi&&this.type===hi,k=p===hi&&this.type!==hi;for(let W=0,X=A.length;W<X;W++){const $=A[W],Z=$.shadow;if(Z===void 0){console.warn("THREE.WebGLShadowMap:",$,"has no shadow.");continue}if(Z.autoUpdate===!1&&Z.needsUpdate===!1)continue;r.copy(Z.mapSize);const oe=Z.getFrameExtents();if(r.multiply(oe),s.copy(Z.mapSize),(r.x>u||r.y>u)&&(r.x>u&&(s.x=Math.floor(u/oe.x),r.x=s.x*oe.x,Z.mapSize.x=s.x),r.y>u&&(s.y=Math.floor(u/oe.y),r.y=s.y*oe.y,Z.mapSize.y=s.y)),Z.map===null||U===!0||k===!0){const ye=this.type!==hi?{minFilter:qt,magFilter:qt}:{};Z.map!==null&&Z.map.dispose(),Z.map=new cr(r.x,r.y,ye),Z.map.texture.name=$.name+".shadowMap",Z.camera.updateProjectionMatrix()}i.setRenderTarget(Z.map),i.clear();const de=Z.getViewportCount();for(let ye=0;ye<de;ye++){const Ue=Z.getViewport(ye);a.set(s.x*Ue.x,s.y*Ue.y,s.x*Ue.z,s.y*Ue.w),G.viewport(a),Z.updateMatrices($,ye),n=Z.getFrustum(),x(R,L,Z.camera,$,this.type)}Z.isPointLightShadow!==!0&&this.type===hi&&T(Z,L),Z.needsUpdate=!1}p=this.type,m.needsUpdate=!1,i.setRenderTarget(E,y,P)};function T(A,R){const L=e.update(v);h.defines.VSM_SAMPLES!==A.blurSamples&&(h.defines.VSM_SAMPLES=A.blurSamples,d.defines.VSM_SAMPLES=A.blurSamples,h.needsUpdate=!0,d.needsUpdate=!0),A.mapPass===null&&(A.mapPass=new cr(r.x,r.y)),h.uniforms.shadow_pass.value=A.map.texture,h.uniforms.resolution.value=A.mapSize,h.uniforms.radius.value=A.radius,i.setRenderTarget(A.mapPass),i.clear(),i.renderBufferDirect(R,null,L,h,v,null),d.uniforms.shadow_pass.value=A.mapPass.texture,d.uniforms.resolution.value=A.mapSize,d.uniforms.radius.value=A.radius,i.setRenderTarget(A.map),i.clear(),i.renderBufferDirect(R,null,L,d,v,null)}function S(A,R,L,E){let y=null;const P=L.isPointLight===!0?A.customDistanceMaterial:A.customDepthMaterial;if(P!==void 0)y=P;else if(y=L.isPointLight===!0?c:o,i.localClippingEnabled&&R.clipShadows===!0&&Array.isArray(R.clippingPlanes)&&R.clippingPlanes.length!==0||R.displacementMap&&R.displacementScale!==0||R.alphaMap&&R.alphaTest>0||R.map&&R.alphaTest>0||R.alphaToCoverage===!0){const G=y.uuid,U=R.uuid;let k=l[G];k===void 0&&(k={},l[G]=k);let W=k[U];W===void 0&&(W=y.clone(),k[U]=W,R.addEventListener("dispose",w)),y=W}if(y.visible=R.visible,y.wireframe=R.wireframe,E===hi?y.side=R.shadowSide!==null?R.shadowSide:R.side:y.side=R.shadowSide!==null?R.shadowSide:f[R.side],y.alphaMap=R.alphaMap,y.alphaTest=R.alphaToCoverage===!0?.5:R.alphaTest,y.map=R.map,y.clipShadows=R.clipShadows,y.clippingPlanes=R.clippingPlanes,y.clipIntersection=R.clipIntersection,y.displacementMap=R.displacementMap,y.displacementScale=R.displacementScale,y.displacementBias=R.displacementBias,y.wireframeLinewidth=R.wireframeLinewidth,y.linewidth=R.linewidth,L.isPointLight===!0&&y.isMeshDistanceMaterial===!0){const G=i.properties.get(y);G.light=L}return y}function x(A,R,L,E,y){if(A.visible===!1)return;if(A.layers.test(R.layers)&&(A.isMesh||A.isLine||A.isPoints)&&(A.castShadow||A.receiveShadow&&y===hi)&&(!A.frustumCulled||n.intersectsObject(A))){A.modelViewMatrix.multiplyMatrices(L.matrixWorldInverse,A.matrixWorld);const U=e.update(A),k=A.material;if(Array.isArray(k)){const W=U.groups;for(let X=0,$=W.length;X<$;X++){const Z=W[X],oe=k[Z.materialIndex];if(oe&&oe.visible){const de=S(A,oe,E,y);A.onBeforeShadow(i,A,R,L,U,de,Z),i.renderBufferDirect(L,null,U,de,A,Z),A.onAfterShadow(i,A,R,L,U,de,Z)}}}else if(k.visible){const W=S(A,k,E,y);A.onBeforeShadow(i,A,R,L,U,W,null),i.renderBufferDirect(L,null,U,W,A,null),A.onAfterShadow(i,A,R,L,U,W,null)}}const G=A.children;for(let U=0,k=G.length;U<k;U++)x(G[U],R,L,E,y)}function w(A){A.target.removeEventListener("dispose",w);for(const L in l){const E=l[L],y=A.target.uuid;y in E&&(E[y].dispose(),delete E[y])}}}const HE={[Nl]:Ul,[Ol]:kl,[Fl]:zl,[Br]:Bl,[Ul]:Nl,[kl]:Ol,[zl]:Fl,[Bl]:Br};function GE(i,e){function t(){let D=!1;const ne=new Qe;let se=null;const pe=new Qe(0,0,0,0);return{setMask:function(te){se!==te&&!D&&(i.colorMask(te,te,te,te),se=te)},setLocked:function(te){D=te},setClear:function(te,J,Se,Ne,ut){ut===!0&&(te*=Ne,J*=Ne,Se*=Ne),ne.set(te,J,Se,Ne),pe.equals(ne)===!1&&(i.clearColor(te,J,Se,Ne),pe.copy(ne))},reset:function(){D=!1,se=null,pe.set(-1,0,0,0)}}}function n(){let D=!1,ne=!1,se=null,pe=null,te=null;return{setReversed:function(J){if(ne!==J){const Se=e.get("EXT_clip_control");J?Se.clipControlEXT(Se.LOWER_LEFT_EXT,Se.ZERO_TO_ONE_EXT):Se.clipControlEXT(Se.LOWER_LEFT_EXT,Se.NEGATIVE_ONE_TO_ONE_EXT),ne=J;const Ne=te;te=null,this.setClear(Ne)}},getReversed:function(){return ne},setTest:function(J){J?K(i.DEPTH_TEST):ge(i.DEPTH_TEST)},setMask:function(J){se!==J&&!D&&(i.depthMask(J),se=J)},setFunc:function(J){if(ne&&(J=HE[J]),pe!==J){switch(J){case Nl:i.depthFunc(i.NEVER);break;case Ul:i.depthFunc(i.ALWAYS);break;case Ol:i.depthFunc(i.LESS);break;case Br:i.depthFunc(i.LEQUAL);break;case Fl:i.depthFunc(i.EQUAL);break;case Bl:i.depthFunc(i.GEQUAL);break;case kl:i.depthFunc(i.GREATER);break;case zl:i.depthFunc(i.NOTEQUAL);break;default:i.depthFunc(i.LEQUAL)}pe=J}},setLocked:function(J){D=J},setClear:function(J){te!==J&&(ne&&(J=1-J),i.clearDepth(J),te=J)},reset:function(){D=!1,se=null,pe=null,te=null,ne=!1}}}function r(){let D=!1,ne=null,se=null,pe=null,te=null,J=null,Se=null,Ne=null,ut=null;return{setTest:function($e){D||($e?K(i.STENCIL_TEST):ge(i.STENCIL_TEST))},setMask:function($e){ne!==$e&&!D&&(i.stencilMask($e),ne=$e)},setFunc:function($e,bi,ii){(se!==$e||pe!==bi||te!==ii)&&(i.stencilFunc($e,bi,ii),se=$e,pe=bi,te=ii)},setOp:function($e,bi,ii){(J!==$e||Se!==bi||Ne!==ii)&&(i.stencilOp($e,bi,ii),J=$e,Se=bi,Ne=ii)},setLocked:function($e){D=$e},setClear:function($e){ut!==$e&&(i.clearStencil($e),ut=$e)},reset:function(){D=!1,ne=null,se=null,pe=null,te=null,J=null,Se=null,Ne=null,ut=null}}}const s=new t,a=new n,o=new r,c=new WeakMap,l=new WeakMap;let u={},f={},h=new WeakMap,d=[],g=null,v=!1,m=null,p=null,T=null,S=null,x=null,w=null,A=null,R=new Pe(0,0,0),L=0,E=!1,y=null,P=null,G=null,U=null,k=null;const W=i.getParameter(i.MAX_COMBINED_TEXTURE_IMAGE_UNITS);let X=!1,$=0;const Z=i.getParameter(i.VERSION);Z.indexOf("WebGL")!==-1?($=parseFloat(/^WebGL (\d)/.exec(Z)[1]),X=$>=1):Z.indexOf("OpenGL ES")!==-1&&($=parseFloat(/^OpenGL ES (\d)/.exec(Z)[1]),X=$>=2);let oe=null,de={};const ye=i.getParameter(i.SCISSOR_BOX),Ue=i.getParameter(i.VIEWPORT),nt=new Qe().fromArray(ye),ct=new Qe().fromArray(Ue);function Ve(D,ne,se,pe){const te=new Uint8Array(4),J=i.createTexture();i.bindTexture(D,J),i.texParameteri(D,i.TEXTURE_MIN_FILTER,i.NEAREST),i.texParameteri(D,i.TEXTURE_MAG_FILTER,i.NEAREST);for(let Se=0;Se<se;Se++)D===i.TEXTURE_3D||D===i.TEXTURE_2D_ARRAY?i.texImage3D(ne,0,i.RGBA,1,1,pe,0,i.RGBA,i.UNSIGNED_BYTE,te):i.texImage2D(ne+Se,0,i.RGBA,1,1,0,i.RGBA,i.UNSIGNED_BYTE,te);return J}const q={};q[i.TEXTURE_2D]=Ve(i.TEXTURE_2D,i.TEXTURE_2D,1),q[i.TEXTURE_CUBE_MAP]=Ve(i.TEXTURE_CUBE_MAP,i.TEXTURE_CUBE_MAP_POSITIVE_X,6),q[i.TEXTURE_2D_ARRAY]=Ve(i.TEXTURE_2D_ARRAY,i.TEXTURE_2D_ARRAY,1,1),q[i.TEXTURE_3D]=Ve(i.TEXTURE_3D,i.TEXTURE_3D,1,1),s.setClear(0,0,0,1),a.setClear(1),o.setClear(0),K(i.DEPTH_TEST),a.setFunc(Br),be(!1),ve(_h),K(i.CULL_FACE),it(Ni);function K(D){u[D]!==!0&&(i.enable(D),u[D]=!0)}function ge(D){u[D]!==!1&&(i.disable(D),u[D]=!1)}function Ce(D,ne){return f[D]!==ne?(i.bindFramebuffer(D,ne),f[D]=ne,D===i.DRAW_FRAMEBUFFER&&(f[i.FRAMEBUFFER]=ne),D===i.FRAMEBUFFER&&(f[i.DRAW_FRAMEBUFFER]=ne),!0):!1}function Me(D,ne){let se=d,pe=!1;if(D){se=h.get(ne),se===void 0&&(se=[],h.set(ne,se));const te=D.textures;if(se.length!==te.length||se[0]!==i.COLOR_ATTACHMENT0){for(let J=0,Se=te.length;J<Se;J++)se[J]=i.COLOR_ATTACHMENT0+J;se.length=te.length,pe=!0}}else se[0]!==i.BACK&&(se[0]=i.BACK,pe=!0);pe&&i.drawBuffers(se)}function Ge(D){return g!==D?(i.useProgram(D),g=D,!0):!1}const Tt={[or]:i.FUNC_ADD,[Cv]:i.FUNC_SUBTRACT,[Iv]:i.FUNC_REVERSE_SUBTRACT};Tt[Pv]=i.MIN,Tt[Dv]=i.MAX;const I={[Lv]:i.ZERO,[Nv]:i.ONE,[Uv]:i.SRC_COLOR,[Dl]:i.SRC_ALPHA,[Hv]:i.SRC_ALPHA_SATURATE,[kv]:i.DST_COLOR,[Fv]:i.DST_ALPHA,[Ov]:i.ONE_MINUS_SRC_COLOR,[Ll]:i.ONE_MINUS_SRC_ALPHA,[zv]:i.ONE_MINUS_DST_COLOR,[Bv]:i.ONE_MINUS_DST_ALPHA,[Gv]:i.CONSTANT_COLOR,[Vv]:i.ONE_MINUS_CONSTANT_COLOR,[Wv]:i.CONSTANT_ALPHA,[Xv]:i.ONE_MINUS_CONSTANT_ALPHA};function it(D,ne,se,pe,te,J,Se,Ne,ut,$e){if(D===Ni){v===!0&&(ge(i.BLEND),v=!1);return}if(v===!1&&(K(i.BLEND),v=!0),D!==Rv){if(D!==m||$e!==E){if((p!==or||x!==or)&&(i.blendEquation(i.FUNC_ADD),p=or,x=or),$e)switch(D){case Fr:i.blendFuncSeparate(i.ONE,i.ONE_MINUS_SRC_ALPHA,i.ONE,i.ONE_MINUS_SRC_ALPHA);break;case Sh:i.blendFunc(i.ONE,i.ONE);break;case Eh:i.blendFuncSeparate(i.ZERO,i.ONE_MINUS_SRC_COLOR,i.ZERO,i.ONE);break;case yh:i.blendFuncSeparate(i.DST_COLOR,i.ONE_MINUS_SRC_ALPHA,i.ZERO,i.ONE);break;default:console.error("THREE.WebGLState: Invalid blending: ",D);break}else switch(D){case Fr:i.blendFuncSeparate(i.SRC_ALPHA,i.ONE_MINUS_SRC_ALPHA,i.ONE,i.ONE_MINUS_SRC_ALPHA);break;case Sh:i.blendFuncSeparate(i.SRC_ALPHA,i.ONE,i.ONE,i.ONE);break;case Eh:console.error("THREE.WebGLState: SubtractiveBlending requires material.premultipliedAlpha = true");break;case yh:console.error("THREE.WebGLState: MultiplyBlending requires material.premultipliedAlpha = true");break;default:console.error("THREE.WebGLState: Invalid blending: ",D);break}T=null,S=null,w=null,A=null,R.set(0,0,0),L=0,m=D,E=$e}return}te=te||ne,J=J||se,Se=Se||pe,(ne!==p||te!==x)&&(i.blendEquationSeparate(Tt[ne],Tt[te]),p=ne,x=te),(se!==T||pe!==S||J!==w||Se!==A)&&(i.blendFuncSeparate(I[se],I[pe],I[J],I[Se]),T=se,S=pe,w=J,A=Se),(Ne.equals(R)===!1||ut!==L)&&(i.blendColor(Ne.r,Ne.g,Ne.b,ut),R.copy(Ne),L=ut),m=D,E=!1}function De(D,ne){D.side===Zn?ge(i.CULL_FACE):K(i.CULL_FACE);let se=D.side===rn;ne&&(se=!se),be(se),D.blending===Fr&&D.transparent===!1?it(Ni):it(D.blending,D.blendEquation,D.blendSrc,D.blendDst,D.blendEquationAlpha,D.blendSrcAlpha,D.blendDstAlpha,D.blendColor,D.blendAlpha,D.premultipliedAlpha),a.setFunc(D.depthFunc),a.setTest(D.depthTest),a.setMask(D.depthWrite),s.setMask(D.colorWrite);const pe=D.stencilWrite;o.setTest(pe),pe&&(o.setMask(D.stencilWriteMask),o.setFunc(D.stencilFunc,D.stencilRef,D.stencilFuncMask),o.setOp(D.stencilFail,D.stencilZFail,D.stencilZPass)),_e(D.polygonOffset,D.polygonOffsetFactor,D.polygonOffsetUnits),D.alphaToCoverage===!0?K(i.SAMPLE_ALPHA_TO_COVERAGE):ge(i.SAMPLE_ALPHA_TO_COVERAGE)}function be(D){y!==D&&(D?i.frontFace(i.CW):i.frontFace(i.CCW),y=D)}function ve(D){D!==bv?(K(i.CULL_FACE),D!==P&&(D===_h?i.cullFace(i.BACK):D===wv?i.cullFace(i.FRONT):i.cullFace(i.FRONT_AND_BACK))):ge(i.CULL_FACE),P=D}function ot(D){D!==G&&(X&&i.lineWidth(D),G=D)}function _e(D,ne,se){D?(K(i.POLYGON_OFFSET_FILL),(U!==ne||k!==se)&&(i.polygonOffset(ne,se),U=ne,k=se)):ge(i.POLYGON_OFFSET_FILL)}function Oe(D){D?K(i.SCISSOR_TEST):ge(i.SCISSOR_TEST)}function vt(D){D===void 0&&(D=i.TEXTURE0+W-1),oe!==D&&(i.activeTexture(D),oe=D)}function dt(D,ne,se){se===void 0&&(oe===null?se=i.TEXTURE0+W-1:se=oe);let pe=de[se];pe===void 0&&(pe={type:void 0,texture:void 0},de[se]=pe),(pe.type!==D||pe.texture!==ne)&&(oe!==se&&(i.activeTexture(se),oe=se),i.bindTexture(D,ne||q[D]),pe.type=D,pe.texture=ne)}function b(){const D=de[oe];D!==void 0&&D.type!==void 0&&(i.bindTexture(D.type,null),D.type=void 0,D.texture=void 0)}function _(){try{i.compressedTexImage2D(...arguments)}catch(D){console.error("THREE.WebGLState:",D)}}function z(){try{i.compressedTexImage3D(...arguments)}catch(D){console.error("THREE.WebGLState:",D)}}function C(){try{i.texSubImage2D(...arguments)}catch(D){console.error("THREE.WebGLState:",D)}}function H(){try{i.texSubImage3D(...arguments)}catch(D){console.error("THREE.WebGLState:",D)}}function B(){try{i.compressedTexSubImage2D(...arguments)}catch(D){console.error("THREE.WebGLState:",D)}}function ee(){try{i.compressedTexSubImage3D(...arguments)}catch(D){console.error("THREE.WebGLState:",D)}}function j(){try{i.texStorage2D(...arguments)}catch(D){console.error("THREE.WebGLState:",D)}}function ae(){try{i.texStorage3D(...arguments)}catch(D){console.error("THREE.WebGLState:",D)}}function ue(){try{i.texImage2D(...arguments)}catch(D){console.error("THREE.WebGLState:",D)}}function Q(){try{i.texImage3D(...arguments)}catch(D){console.error("THREE.WebGLState:",D)}}function fe(D){nt.equals(D)===!1&&(i.scissor(D.x,D.y,D.z,D.w),nt.copy(D))}function we(D){ct.equals(D)===!1&&(i.viewport(D.x,D.y,D.z,D.w),ct.copy(D))}function Ee(D,ne){let se=l.get(ne);se===void 0&&(se=new WeakMap,l.set(ne,se));let pe=se.get(D);pe===void 0&&(pe=i.getUniformBlockIndex(ne,D.name),se.set(D,pe))}function le(D,ne){const pe=l.get(ne).get(D);c.get(ne)!==pe&&(i.uniformBlockBinding(ne,pe,D.__bindingPointIndex),c.set(ne,pe))}function Le(){i.disable(i.BLEND),i.disable(i.CULL_FACE),i.disable(i.DEPTH_TEST),i.disable(i.POLYGON_OFFSET_FILL),i.disable(i.SCISSOR_TEST),i.disable(i.STENCIL_TEST),i.disable(i.SAMPLE_ALPHA_TO_COVERAGE),i.blendEquation(i.FUNC_ADD),i.blendFunc(i.ONE,i.ZERO),i.blendFuncSeparate(i.ONE,i.ZERO,i.ONE,i.ZERO),i.blendColor(0,0,0,0),i.colorMask(!0,!0,!0,!0),i.clearColor(0,0,0,0),i.depthMask(!0),i.depthFunc(i.LESS),a.setReversed(!1),i.clearDepth(1),i.stencilMask(4294967295),i.stencilFunc(i.ALWAYS,0,4294967295),i.stencilOp(i.KEEP,i.KEEP,i.KEEP),i.clearStencil(0),i.cullFace(i.BACK),i.frontFace(i.CCW),i.polygonOffset(0,0),i.activeTexture(i.TEXTURE0),i.bindFramebuffer(i.FRAMEBUFFER,null),i.bindFramebuffer(i.DRAW_FRAMEBUFFER,null),i.bindFramebuffer(i.READ_FRAMEBUFFER,null),i.useProgram(null),i.lineWidth(1),i.scissor(0,0,i.canvas.width,i.canvas.height),i.viewport(0,0,i.canvas.width,i.canvas.height),u={},oe=null,de={},f={},h=new WeakMap,d=[],g=null,v=!1,m=null,p=null,T=null,S=null,x=null,w=null,A=null,R=new Pe(0,0,0),L=0,E=!1,y=null,P=null,G=null,U=null,k=null,nt.set(0,0,i.canvas.width,i.canvas.height),ct.set(0,0,i.canvas.width,i.canvas.height),s.reset(),a.reset(),o.reset()}return{buffers:{color:s,depth:a,stencil:o},enable:K,disable:ge,bindFramebuffer:Ce,drawBuffers:Me,useProgram:Ge,setBlending:it,setMaterial:De,setFlipSided:be,setCullFace:ve,setLineWidth:ot,setPolygonOffset:_e,setScissorTest:Oe,activeTexture:vt,bindTexture:dt,unbindTexture:b,compressedTexImage2D:_,compressedTexImage3D:z,texImage2D:ue,texImage3D:Q,updateUBOMapping:Ee,uniformBlockBinding:le,texStorage2D:j,texStorage3D:ae,texSubImage2D:C,texSubImage3D:H,compressedTexSubImage2D:B,compressedTexSubImage3D:ee,scissor:fe,viewport:we,reset:Le}}function VE(i,e,t,n,r,s,a){const o=e.has("WEBGL_multisampled_render_to_texture")?e.get("WEBGL_multisampled_render_to_texture"):null,c=typeof navigator>"u"?!1:/OculusBrowser/g.test(navigator.userAgent),l=new Xe,u=new WeakMap;let f;const h=new WeakMap;let d=!1;try{d=typeof OffscreenCanvas<"u"&&new OffscreenCanvas(1,1).getContext("2d")!==null}catch{}function g(b,_){return d?new OffscreenCanvas(b,_):Qs("canvas")}function v(b,_,z){let C=1;const H=dt(b);if((H.width>z||H.height>z)&&(C=z/Math.max(H.width,H.height)),C<1)if(typeof HTMLImageElement<"u"&&b instanceof HTMLImageElement||typeof HTMLCanvasElement<"u"&&b instanceof HTMLCanvasElement||typeof ImageBitmap<"u"&&b instanceof ImageBitmap||typeof VideoFrame<"u"&&b instanceof VideoFrame){const B=Math.floor(C*H.width),ee=Math.floor(C*H.height);f===void 0&&(f=g(B,ee));const j=_?g(B,ee):f;return j.width=B,j.height=ee,j.getContext("2d").drawImage(b,0,0,B,ee),console.warn("THREE.WebGLRenderer: Texture has been resized from ("+H.width+"x"+H.height+") to ("+B+"x"+ee+")."),j}else return"data"in b&&console.warn("THREE.WebGLRenderer: Image in DataTexture is too big ("+H.width+"x"+H.height+")."),b;return b}function m(b){return b.generateMipmaps}function p(b){i.generateMipmap(b)}function T(b){return b.isWebGLCubeRenderTarget?i.TEXTURE_CUBE_MAP:b.isWebGL3DRenderTarget?i.TEXTURE_3D:b.isWebGLArrayRenderTarget||b.isCompressedArrayTexture?i.TEXTURE_2D_ARRAY:i.TEXTURE_2D}function S(b,_,z,C,H=!1){if(b!==null){if(i[b]!==void 0)return i[b];console.warn("THREE.WebGLRenderer: Attempt to use non-existing WebGL internal format '"+b+"'")}let B=_;if(_===i.RED&&(z===i.FLOAT&&(B=i.R32F),z===i.HALF_FLOAT&&(B=i.R16F),z===i.UNSIGNED_BYTE&&(B=i.R8)),_===i.RED_INTEGER&&(z===i.UNSIGNED_BYTE&&(B=i.R8UI),z===i.UNSIGNED_SHORT&&(B=i.R16UI),z===i.UNSIGNED_INT&&(B=i.R32UI),z===i.BYTE&&(B=i.R8I),z===i.SHORT&&(B=i.R16I),z===i.INT&&(B=i.R32I)),_===i.RG&&(z===i.FLOAT&&(B=i.RG32F),z===i.HALF_FLOAT&&(B=i.RG16F),z===i.UNSIGNED_BYTE&&(B=i.RG8)),_===i.RG_INTEGER&&(z===i.UNSIGNED_BYTE&&(B=i.RG8UI),z===i.UNSIGNED_SHORT&&(B=i.RG16UI),z===i.UNSIGNED_INT&&(B=i.RG32UI),z===i.BYTE&&(B=i.RG8I),z===i.SHORT&&(B=i.RG16I),z===i.INT&&(B=i.RG32I)),_===i.RGB_INTEGER&&(z===i.UNSIGNED_BYTE&&(B=i.RGB8UI),z===i.UNSIGNED_SHORT&&(B=i.RGB16UI),z===i.UNSIGNED_INT&&(B=i.RGB32UI),z===i.BYTE&&(B=i.RGB8I),z===i.SHORT&&(B=i.RGB16I),z===i.INT&&(B=i.RGB32I)),_===i.RGBA_INTEGER&&(z===i.UNSIGNED_BYTE&&(B=i.RGBA8UI),z===i.UNSIGNED_SHORT&&(B=i.RGBA16UI),z===i.UNSIGNED_INT&&(B=i.RGBA32UI),z===i.BYTE&&(B=i.RGBA8I),z===i.SHORT&&(B=i.RGBA16I),z===i.INT&&(B=i.RGBA32I)),_===i.RGB&&(z===i.UNSIGNED_INT_5_9_9_9_REV&&(B=i.RGB9_E5),z===i.UNSIGNED_INT_10F_11F_11F_REV&&(B=i.R11F_G11F_B10F)),_===i.RGBA){const ee=H?$a:Ze.getTransfer(C);z===i.FLOAT&&(B=i.RGBA32F),z===i.HALF_FLOAT&&(B=i.RGBA16F),z===i.UNSIGNED_BYTE&&(B=ee===rt?i.SRGB8_ALPHA8:i.RGBA8),z===i.UNSIGNED_SHORT_4_4_4_4&&(B=i.RGBA4),z===i.UNSIGNED_SHORT_5_5_5_1&&(B=i.RGB5_A1)}return(B===i.R16F||B===i.R32F||B===i.RG16F||B===i.RG32F||B===i.RGBA16F||B===i.RGBA32F)&&e.get("EXT_color_buffer_float"),B}function x(b,_){let z;return b?_===null||_===lr||_===Xs?z=i.DEPTH24_STENCIL8:_===Dn?z=i.DEPTH32F_STENCIL8:_===Vs&&(z=i.DEPTH24_STENCIL8,console.warn("DepthTexture: 16 bit depth attachment is not supported with stencil. Using 24-bit attachment.")):_===null||_===lr||_===Xs?z=i.DEPTH_COMPONENT24:_===Dn?z=i.DEPTH_COMPONENT32F:_===Vs&&(z=i.DEPTH_COMPONENT16),z}function w(b,_){return m(b)===!0||b.isFramebufferTexture&&b.minFilter!==qt&&b.minFilter!==hn?Math.log2(Math.max(_.width,_.height))+1:b.mipmaps!==void 0&&b.mipmaps.length>0?b.mipmaps.length:b.isCompressedTexture&&Array.isArray(b.image)?_.mipmaps.length:1}function A(b){const _=b.target;_.removeEventListener("dispose",A),L(_),_.isVideoTexture&&u.delete(_)}function R(b){const _=b.target;_.removeEventListener("dispose",R),y(_)}function L(b){const _=n.get(b);if(_.__webglInit===void 0)return;const z=b.source,C=h.get(z);if(C){const H=C[_.__cacheKey];H.usedTimes--,H.usedTimes===0&&E(b),Object.keys(C).length===0&&h.delete(z)}n.remove(b)}function E(b){const _=n.get(b);i.deleteTexture(_.__webglTexture);const z=b.source,C=h.get(z);delete C[_.__cacheKey],a.memory.textures--}function y(b){const _=n.get(b);if(b.depthTexture&&(b.depthTexture.dispose(),n.remove(b.depthTexture)),b.isWebGLCubeRenderTarget)for(let C=0;C<6;C++){if(Array.isArray(_.__webglFramebuffer[C]))for(let H=0;H<_.__webglFramebuffer[C].length;H++)i.deleteFramebuffer(_.__webglFramebuffer[C][H]);else i.deleteFramebuffer(_.__webglFramebuffer[C]);_.__webglDepthbuffer&&i.deleteRenderbuffer(_.__webglDepthbuffer[C])}else{if(Array.isArray(_.__webglFramebuffer))for(let C=0;C<_.__webglFramebuffer.length;C++)i.deleteFramebuffer(_.__webglFramebuffer[C]);else i.deleteFramebuffer(_.__webglFramebuffer);if(_.__webglDepthbuffer&&i.deleteRenderbuffer(_.__webglDepthbuffer),_.__webglMultisampledFramebuffer&&i.deleteFramebuffer(_.__webglMultisampledFramebuffer),_.__webglColorRenderbuffer)for(let C=0;C<_.__webglColorRenderbuffer.length;C++)_.__webglColorRenderbuffer[C]&&i.deleteRenderbuffer(_.__webglColorRenderbuffer[C]);_.__webglDepthRenderbuffer&&i.deleteRenderbuffer(_.__webglDepthRenderbuffer)}const z=b.textures;for(let C=0,H=z.length;C<H;C++){const B=n.get(z[C]);B.__webglTexture&&(i.deleteTexture(B.__webglTexture),a.memory.textures--),n.remove(z[C])}n.remove(b)}let P=0;function G(){P=0}function U(){const b=P;return b>=r.maxTextures&&console.warn("THREE.WebGLTextures: Trying to use "+b+" texture units while this GPU supports only "+r.maxTextures),P+=1,b}function k(b){const _=[];return _.push(b.wrapS),_.push(b.wrapT),_.push(b.wrapR||0),_.push(b.magFilter),_.push(b.minFilter),_.push(b.anisotropy),_.push(b.internalFormat),_.push(b.format),_.push(b.type),_.push(b.generateMipmaps),_.push(b.premultiplyAlpha),_.push(b.flipY),_.push(b.unpackAlignment),_.push(b.colorSpace),_.join()}function W(b,_){const z=n.get(b);if(b.isVideoTexture&&Oe(b),b.isRenderTargetTexture===!1&&b.isExternalTexture!==!0&&b.version>0&&z.__version!==b.version){const C=b.image;if(C===null)console.warn("THREE.WebGLRenderer: Texture marked for update but no image data found.");else if(C.complete===!1)console.warn("THREE.WebGLRenderer: Texture marked for update but image is incomplete");else{q(z,b,_);return}}else b.isExternalTexture&&(z.__webglTexture=b.sourceTexture?b.sourceTexture:null);t.bindTexture(i.TEXTURE_2D,z.__webglTexture,i.TEXTURE0+_)}function X(b,_){const z=n.get(b);if(b.isRenderTargetTexture===!1&&b.version>0&&z.__version!==b.version){q(z,b,_);return}t.bindTexture(i.TEXTURE_2D_ARRAY,z.__webglTexture,i.TEXTURE0+_)}function $(b,_){const z=n.get(b);if(b.isRenderTargetTexture===!1&&b.version>0&&z.__version!==b.version){q(z,b,_);return}t.bindTexture(i.TEXTURE_3D,z.__webglTexture,i.TEXTURE0+_)}function Z(b,_){const z=n.get(b);if(b.version>0&&z.__version!==b.version){K(z,b,_);return}t.bindTexture(i.TEXTURE_CUBE_MAP,z.__webglTexture,i.TEXTURE0+_)}const oe={[Hr]:i.REPEAT,[Oi]:i.CLAMP_TO_EDGE,[ja]:i.MIRRORED_REPEAT},de={[qt]:i.NEAREST,[wh]:i.NEAREST_MIPMAP_NEAREST,[Gs]:i.NEAREST_MIPMAP_LINEAR,[hn]:i.LINEAR,[Za]:i.LINEAR_MIPMAP_NEAREST,[pi]:i.LINEAR_MIPMAP_LINEAR},ye={[o_]:i.NEVER,[d_]:i.ALWAYS,[l_]:i.LESS,[Hh]:i.LEQUAL,[c_]:i.EQUAL,[h_]:i.GEQUAL,[u_]:i.GREATER,[f_]:i.NOTEQUAL};function Ue(b,_){if(_.type===Dn&&e.has("OES_texture_float_linear")===!1&&(_.magFilter===hn||_.magFilter===Za||_.magFilter===Gs||_.magFilter===pi||_.minFilter===hn||_.minFilter===Za||_.minFilter===Gs||_.minFilter===pi)&&console.warn("THREE.WebGLRenderer: Unable to use linear filtering with floating point textures. OES_texture_float_linear not supported on this device."),i.texParameteri(b,i.TEXTURE_WRAP_S,oe[_.wrapS]),i.texParameteri(b,i.TEXTURE_WRAP_T,oe[_.wrapT]),(b===i.TEXTURE_3D||b===i.TEXTURE_2D_ARRAY)&&i.texParameteri(b,i.TEXTURE_WRAP_R,oe[_.wrapR]),i.texParameteri(b,i.TEXTURE_MAG_FILTER,de[_.magFilter]),i.texParameteri(b,i.TEXTURE_MIN_FILTER,de[_.minFilter]),_.compareFunction&&(i.texParameteri(b,i.TEXTURE_COMPARE_MODE,i.COMPARE_REF_TO_TEXTURE),i.texParameteri(b,i.TEXTURE_COMPARE_FUNC,ye[_.compareFunction])),e.has("EXT_texture_filter_anisotropic")===!0){if(_.magFilter===qt||_.minFilter!==Gs&&_.minFilter!==pi||_.type===Dn&&e.has("OES_texture_float_linear")===!1)return;if(_.anisotropy>1||n.get(_).__currentAnisotropy){const z=e.get("EXT_texture_filter_anisotropic");i.texParameterf(b,z.TEXTURE_MAX_ANISOTROPY_EXT,Math.min(_.anisotropy,r.getMaxAnisotropy())),n.get(_).__currentAnisotropy=_.anisotropy}}}function nt(b,_){let z=!1;b.__webglInit===void 0&&(b.__webglInit=!0,_.addEventListener("dispose",A));const C=_.source;let H=h.get(C);H===void 0&&(H={},h.set(C,H));const B=k(_);if(B!==b.__cacheKey){H[B]===void 0&&(H[B]={texture:i.createTexture(),usedTimes:0},a.memory.textures++,z=!0),H[B].usedTimes++;const ee=H[b.__cacheKey];ee!==void 0&&(H[b.__cacheKey].usedTimes--,ee.usedTimes===0&&E(_)),b.__cacheKey=B,b.__webglTexture=H[B].texture}return z}function ct(b,_,z){return Math.floor(Math.floor(b/z)/_)}function Ve(b,_,z,C){const B=b.updateRanges;if(B.length===0)t.texSubImage2D(i.TEXTURE_2D,0,0,0,_.width,_.height,z,C,_.data);else{B.sort((Q,fe)=>Q.start-fe.start);let ee=0;for(let Q=1;Q<B.length;Q++){const fe=B[ee],we=B[Q],Ee=fe.start+fe.count,le=ct(we.start,_.width,4),Le=ct(fe.start,_.width,4);we.start<=Ee+1&&le===Le&&ct(we.start+we.count-1,_.width,4)===le?fe.count=Math.max(fe.count,we.start+we.count-fe.start):(++ee,B[ee]=we)}B.length=ee+1;const j=i.getParameter(i.UNPACK_ROW_LENGTH),ae=i.getParameter(i.UNPACK_SKIP_PIXELS),ue=i.getParameter(i.UNPACK_SKIP_ROWS);i.pixelStorei(i.UNPACK_ROW_LENGTH,_.width);for(let Q=0,fe=B.length;Q<fe;Q++){const we=B[Q],Ee=Math.floor(we.start/4),le=Math.ceil(we.count/4),Le=Ee%_.width,D=Math.floor(Ee/_.width),ne=le,se=1;i.pixelStorei(i.UNPACK_SKIP_PIXELS,Le),i.pixelStorei(i.UNPACK_SKIP_ROWS,D),t.texSubImage2D(i.TEXTURE_2D,0,Le,D,ne,se,z,C,_.data)}b.clearUpdateRanges(),i.pixelStorei(i.UNPACK_ROW_LENGTH,j),i.pixelStorei(i.UNPACK_SKIP_PIXELS,ae),i.pixelStorei(i.UNPACK_SKIP_ROWS,ue)}}function q(b,_,z){let C=i.TEXTURE_2D;(_.isDataArrayTexture||_.isCompressedArrayTexture)&&(C=i.TEXTURE_2D_ARRAY),_.isData3DTexture&&(C=i.TEXTURE_3D);const H=nt(b,_),B=_.source;t.bindTexture(C,b.__webglTexture,i.TEXTURE0+z);const ee=n.get(B);if(B.version!==ee.__version||H===!0){t.activeTexture(i.TEXTURE0+z);const j=Ze.getPrimaries(Ze.workingColorSpace),ae=_.colorSpace===Fi?null:Ze.getPrimaries(_.colorSpace),ue=_.colorSpace===Fi||j===ae?i.NONE:i.BROWSER_DEFAULT_WEBGL;i.pixelStorei(i.UNPACK_FLIP_Y_WEBGL,_.flipY),i.pixelStorei(i.UNPACK_PREMULTIPLY_ALPHA_WEBGL,_.premultiplyAlpha),i.pixelStorei(i.UNPACK_ALIGNMENT,_.unpackAlignment),i.pixelStorei(i.UNPACK_COLORSPACE_CONVERSION_WEBGL,ue);let Q=v(_.image,!1,r.maxTextureSize);Q=vt(_,Q);const fe=s.convert(_.format,_.colorSpace),we=s.convert(_.type);let Ee=S(_.internalFormat,fe,we,_.colorSpace,_.isVideoTexture);Ue(C,_);let le;const Le=_.mipmaps,D=_.isVideoTexture!==!0,ne=ee.__version===void 0||H===!0,se=B.dataReady,pe=w(_,Q);if(_.isDepthTexture)Ee=x(_.format===js,_.type),ne&&(D?t.texStorage2D(i.TEXTURE_2D,1,Ee,Q.width,Q.height):t.texImage2D(i.TEXTURE_2D,0,Ee,Q.width,Q.height,0,fe,we,null));else if(_.isDataTexture)if(Le.length>0){D&&ne&&t.texStorage2D(i.TEXTURE_2D,pe,Ee,Le[0].width,Le[0].height);for(let te=0,J=Le.length;te<J;te++)le=Le[te],D?se&&t.texSubImage2D(i.TEXTURE_2D,te,0,0,le.width,le.height,fe,we,le.data):t.texImage2D(i.TEXTURE_2D,te,Ee,le.width,le.height,0,fe,we,le.data);_.generateMipmaps=!1}else D?(ne&&t.texStorage2D(i.TEXTURE_2D,pe,Ee,Q.width,Q.height),se&&Ve(_,Q,fe,we)):t.texImage2D(i.TEXTURE_2D,0,Ee,Q.width,Q.height,0,fe,we,Q.data);else if(_.isCompressedTexture)if(_.isCompressedArrayTexture){D&&ne&&t.texStorage3D(i.TEXTURE_2D_ARRAY,pe,Ee,Le[0].width,Le[0].height,Q.depth);for(let te=0,J=Le.length;te<J;te++)if(le=Le[te],_.format!==En)if(fe!==null)if(D){if(se)if(_.layerUpdates.size>0){const Se=Wd(le.width,le.height,_.format,_.type);for(const Ne of _.layerUpdates){const ut=le.data.subarray(Ne*Se/le.data.BYTES_PER_ELEMENT,(Ne+1)*Se/le.data.BYTES_PER_ELEMENT);t.compressedTexSubImage3D(i.TEXTURE_2D_ARRAY,te,0,0,Ne,le.width,le.height,1,fe,ut)}_.clearLayerUpdates()}else t.compressedTexSubImage3D(i.TEXTURE_2D_ARRAY,te,0,0,0,le.width,le.height,Q.depth,fe,le.data)}else t.compressedTexImage3D(i.TEXTURE_2D_ARRAY,te,Ee,le.width,le.height,Q.depth,0,le.data,0,0);else console.warn("THREE.WebGLRenderer: Attempt to load unsupported compressed texture format in .uploadTexture()");else D?se&&t.texSubImage3D(i.TEXTURE_2D_ARRAY,te,0,0,0,le.width,le.height,Q.depth,fe,we,le.data):t.texImage3D(i.TEXTURE_2D_ARRAY,te,Ee,le.width,le.height,Q.depth,0,fe,we,le.data)}else{D&&ne&&t.texStorage2D(i.TEXTURE_2D,pe,Ee,Le[0].width,Le[0].height);for(let te=0,J=Le.length;te<J;te++)le=Le[te],_.format!==En?fe!==null?D?se&&t.compressedTexSubImage2D(i.TEXTURE_2D,te,0,0,le.width,le.height,fe,le.data):t.compressedTexImage2D(i.TEXTURE_2D,te,Ee,le.width,le.height,0,le.data):console.warn("THREE.WebGLRenderer: Attempt to load unsupported compressed texture format in .uploadTexture()"):D?se&&t.texSubImage2D(i.TEXTURE_2D,te,0,0,le.width,le.height,fe,we,le.data):t.texImage2D(i.TEXTURE_2D,te,Ee,le.width,le.height,0,fe,we,le.data)}else if(_.isDataArrayTexture)if(D){if(ne&&t.texStorage3D(i.TEXTURE_2D_ARRAY,pe,Ee,Q.width,Q.height,Q.depth),se)if(_.layerUpdates.size>0){const te=Wd(Q.width,Q.height,_.format,_.type);for(const J of _.layerUpdates){const Se=Q.data.subarray(J*te/Q.data.BYTES_PER_ELEMENT,(J+1)*te/Q.data.BYTES_PER_ELEMENT);t.texSubImage3D(i.TEXTURE_2D_ARRAY,0,0,0,J,Q.width,Q.height,1,fe,we,Se)}_.clearLayerUpdates()}else t.texSubImage3D(i.TEXTURE_2D_ARRAY,0,0,0,0,Q.width,Q.height,Q.depth,fe,we,Q.data)}else t.texImage3D(i.TEXTURE_2D_ARRAY,0,Ee,Q.width,Q.height,Q.depth,0,fe,we,Q.data);else if(_.isData3DTexture)D?(ne&&t.texStorage3D(i.TEXTURE_3D,pe,Ee,Q.width,Q.height,Q.depth),se&&t.texSubImage3D(i.TEXTURE_3D,0,0,0,0,Q.width,Q.height,Q.depth,fe,we,Q.data)):t.texImage3D(i.TEXTURE_3D,0,Ee,Q.width,Q.height,Q.depth,0,fe,we,Q.data);else if(_.isFramebufferTexture){if(ne)if(D)t.texStorage2D(i.TEXTURE_2D,pe,Ee,Q.width,Q.height);else{let te=Q.width,J=Q.height;for(let Se=0;Se<pe;Se++)t.texImage2D(i.TEXTURE_2D,Se,Ee,te,J,0,fe,we,null),te>>=1,J>>=1}}else if(Le.length>0){if(D&&ne){const te=dt(Le[0]);t.texStorage2D(i.TEXTURE_2D,pe,Ee,te.width,te.height)}for(let te=0,J=Le.length;te<J;te++)le=Le[te],D?se&&t.texSubImage2D(i.TEXTURE_2D,te,0,0,fe,we,le):t.texImage2D(i.TEXTURE_2D,te,Ee,fe,we,le);_.generateMipmaps=!1}else if(D){if(ne){const te=dt(Q);t.texStorage2D(i.TEXTURE_2D,pe,Ee,te.width,te.height)}se&&t.texSubImage2D(i.TEXTURE_2D,0,0,0,fe,we,Q)}else t.texImage2D(i.TEXTURE_2D,0,Ee,fe,we,Q);m(_)&&p(C),ee.__version=B.version,_.onUpdate&&_.onUpdate(_)}b.__version=_.version}function K(b,_,z){if(_.image.length!==6)return;const C=nt(b,_),H=_.source;t.bindTexture(i.TEXTURE_CUBE_MAP,b.__webglTexture,i.TEXTURE0+z);const B=n.get(H);if(H.version!==B.__version||C===!0){t.activeTexture(i.TEXTURE0+z);const ee=Ze.getPrimaries(Ze.workingColorSpace),j=_.colorSpace===Fi?null:Ze.getPrimaries(_.colorSpace),ae=_.colorSpace===Fi||ee===j?i.NONE:i.BROWSER_DEFAULT_WEBGL;i.pixelStorei(i.UNPACK_FLIP_Y_WEBGL,_.flipY),i.pixelStorei(i.UNPACK_PREMULTIPLY_ALPHA_WEBGL,_.premultiplyAlpha),i.pixelStorei(i.UNPACK_ALIGNMENT,_.unpackAlignment),i.pixelStorei(i.UNPACK_COLORSPACE_CONVERSION_WEBGL,ae);const ue=_.isCompressedTexture||_.image[0].isCompressedTexture,Q=_.image[0]&&_.image[0].isDataTexture,fe=[];for(let J=0;J<6;J++)!ue&&!Q?fe[J]=v(_.image[J],!0,r.maxCubemapSize):fe[J]=Q?_.image[J].image:_.image[J],fe[J]=vt(_,fe[J]);const we=fe[0],Ee=s.convert(_.format,_.colorSpace),le=s.convert(_.type),Le=S(_.internalFormat,Ee,le,_.colorSpace),D=_.isVideoTexture!==!0,ne=B.__version===void 0||C===!0,se=H.dataReady;let pe=w(_,we);Ue(i.TEXTURE_CUBE_MAP,_);let te;if(ue){D&&ne&&t.texStorage2D(i.TEXTURE_CUBE_MAP,pe,Le,we.width,we.height);for(let J=0;J<6;J++){te=fe[J].mipmaps;for(let Se=0;Se<te.length;Se++){const Ne=te[Se];_.format!==En?Ee!==null?D?se&&t.compressedTexSubImage2D(i.TEXTURE_CUBE_MAP_POSITIVE_X+J,Se,0,0,Ne.width,Ne.height,Ee,Ne.data):t.compressedTexImage2D(i.TEXTURE_CUBE_MAP_POSITIVE_X+J,Se,Le,Ne.width,Ne.height,0,Ne.data):console.warn("THREE.WebGLRenderer: Attempt to load unsupported compressed texture format in .setTextureCube()"):D?se&&t.texSubImage2D(i.TEXTURE_CUBE_MAP_POSITIVE_X+J,Se,0,0,Ne.width,Ne.height,Ee,le,Ne.data):t.texImage2D(i.TEXTURE_CUBE_MAP_POSITIVE_X+J,Se,Le,Ne.width,Ne.height,0,Ee,le,Ne.data)}}}else{if(te=_.mipmaps,D&&ne){te.length>0&&pe++;const J=dt(fe[0]);t.texStorage2D(i.TEXTURE_CUBE_MAP,pe,Le,J.width,J.height)}for(let J=0;J<6;J++)if(Q){D?se&&t.texSubImage2D(i.TEXTURE_CUBE_MAP_POSITIVE_X+J,0,0,0,fe[J].width,fe[J].height,Ee,le,fe[J].data):t.texImage2D(i.TEXTURE_CUBE_MAP_POSITIVE_X+J,0,Le,fe[J].width,fe[J].height,0,Ee,le,fe[J].data);for(let Se=0;Se<te.length;Se++){const ut=te[Se].image[J].image;D?se&&t.texSubImage2D(i.TEXTURE_CUBE_MAP_POSITIVE_X+J,Se+1,0,0,ut.width,ut.height,Ee,le,ut.data):t.texImage2D(i.TEXTURE_CUBE_MAP_POSITIVE_X+J,Se+1,Le,ut.width,ut.height,0,Ee,le,ut.data)}}else{D?se&&t.texSubImage2D(i.TEXTURE_CUBE_MAP_POSITIVE_X+J,0,0,0,Ee,le,fe[J]):t.texImage2D(i.TEXTURE_CUBE_MAP_POSITIVE_X+J,0,Le,Ee,le,fe[J]);for(let Se=0;Se<te.length;Se++){const Ne=te[Se];D?se&&t.texSubImage2D(i.TEXTURE_CUBE_MAP_POSITIVE_X+J,Se+1,0,0,Ee,le,Ne.image[J]):t.texImage2D(i.TEXTURE_CUBE_MAP_POSITIVE_X+J,Se+1,Le,Ee,le,Ne.image[J])}}}m(_)&&p(i.TEXTURE_CUBE_MAP),B.__version=H.version,_.onUpdate&&_.onUpdate(_)}b.__version=_.version}function ge(b,_,z,C,H,B){const ee=s.convert(z.format,z.colorSpace),j=s.convert(z.type),ae=S(z.internalFormat,ee,j,z.colorSpace),ue=n.get(_),Q=n.get(z);if(Q.__renderTarget=_,!ue.__hasExternalTextures){const fe=Math.max(1,_.width>>B),we=Math.max(1,_.height>>B);H===i.TEXTURE_3D||H===i.TEXTURE_2D_ARRAY?t.texImage3D(H,B,ae,fe,we,_.depth,0,ee,j,null):t.texImage2D(H,B,ae,fe,we,0,ee,j,null)}t.bindFramebuffer(i.FRAMEBUFFER,b),_e(_)?o.framebufferTexture2DMultisampleEXT(i.FRAMEBUFFER,C,H,Q.__webglTexture,0,ot(_)):(H===i.TEXTURE_2D||H>=i.TEXTURE_CUBE_MAP_POSITIVE_X&&H<=i.TEXTURE_CUBE_MAP_NEGATIVE_Z)&&i.framebufferTexture2D(i.FRAMEBUFFER,C,H,Q.__webglTexture,B),t.bindFramebuffer(i.FRAMEBUFFER,null)}function Ce(b,_,z){if(i.bindRenderbuffer(i.RENDERBUFFER,b),_.depthBuffer){const C=_.depthTexture,H=C&&C.isDepthTexture?C.type:null,B=x(_.stencilBuffer,H),ee=_.stencilBuffer?i.DEPTH_STENCIL_ATTACHMENT:i.DEPTH_ATTACHMENT,j=ot(_);_e(_)?o.renderbufferStorageMultisampleEXT(i.RENDERBUFFER,j,B,_.width,_.height):z?i.renderbufferStorageMultisample(i.RENDERBUFFER,j,B,_.width,_.height):i.renderbufferStorage(i.RENDERBUFFER,B,_.width,_.height),i.framebufferRenderbuffer(i.FRAMEBUFFER,ee,i.RENDERBUFFER,b)}else{const C=_.textures;for(let H=0;H<C.length;H++){const B=C[H],ee=s.convert(B.format,B.colorSpace),j=s.convert(B.type),ae=S(B.internalFormat,ee,j,B.colorSpace),ue=ot(_);z&&_e(_)===!1?i.renderbufferStorageMultisample(i.RENDERBUFFER,ue,ae,_.width,_.height):_e(_)?o.renderbufferStorageMultisampleEXT(i.RENDERBUFFER,ue,ae,_.width,_.height):i.renderbufferStorage(i.RENDERBUFFER,ae,_.width,_.height)}}i.bindRenderbuffer(i.RENDERBUFFER,null)}function Me(b,_){if(_&&_.isWebGLCubeRenderTarget)throw new Error("Depth Texture with cube render targets is not supported");if(t.bindFramebuffer(i.FRAMEBUFFER,b),!(_.depthTexture&&_.depthTexture.isDepthTexture))throw new Error("renderTarget.depthTexture must be an instance of THREE.DepthTexture");const C=n.get(_.depthTexture);C.__renderTarget=_,(!C.__webglTexture||_.depthTexture.image.width!==_.width||_.depthTexture.image.height!==_.height)&&(_.depthTexture.image.width=_.width,_.depthTexture.image.height=_.height,_.depthTexture.needsUpdate=!0),W(_.depthTexture,0);const H=C.__webglTexture,B=ot(_);if(_.depthTexture.format===Ys)_e(_)?o.framebufferTexture2DMultisampleEXT(i.FRAMEBUFFER,i.DEPTH_ATTACHMENT,i.TEXTURE_2D,H,0,B):i.framebufferTexture2D(i.FRAMEBUFFER,i.DEPTH_ATTACHMENT,i.TEXTURE_2D,H,0);else if(_.depthTexture.format===js)_e(_)?o.framebufferTexture2DMultisampleEXT(i.FRAMEBUFFER,i.DEPTH_STENCIL_ATTACHMENT,i.TEXTURE_2D,H,0,B):i.framebufferTexture2D(i.FRAMEBUFFER,i.DEPTH_STENCIL_ATTACHMENT,i.TEXTURE_2D,H,0);else throw new Error("Unknown depthTexture format")}function Ge(b){const _=n.get(b),z=b.isWebGLCubeRenderTarget===!0;if(_.__boundDepthTexture!==b.depthTexture){const C=b.depthTexture;if(_.__depthDisposeCallback&&_.__depthDisposeCallback(),C){const H=()=>{delete _.__boundDepthTexture,delete _.__depthDisposeCallback,C.removeEventListener("dispose",H)};C.addEventListener("dispose",H),_.__depthDisposeCallback=H}_.__boundDepthTexture=C}if(b.depthTexture&&!_.__autoAllocateDepthBuffer){if(z)throw new Error("target.depthTexture not supported in Cube render targets");const C=b.texture.mipmaps;C&&C.length>0?Me(_.__webglFramebuffer[0],b):Me(_.__webglFramebuffer,b)}else if(z){_.__webglDepthbuffer=[];for(let C=0;C<6;C++)if(t.bindFramebuffer(i.FRAMEBUFFER,_.__webglFramebuffer[C]),_.__webglDepthbuffer[C]===void 0)_.__webglDepthbuffer[C]=i.createRenderbuffer(),Ce(_.__webglDepthbuffer[C],b,!1);else{const H=b.stencilBuffer?i.DEPTH_STENCIL_ATTACHMENT:i.DEPTH_ATTACHMENT,B=_.__webglDepthbuffer[C];i.bindRenderbuffer(i.RENDERBUFFER,B),i.framebufferRenderbuffer(i.FRAMEBUFFER,H,i.RENDERBUFFER,B)}}else{const C=b.texture.mipmaps;if(C&&C.length>0?t.bindFramebuffer(i.FRAMEBUFFER,_.__webglFramebuffer[0]):t.bindFramebuffer(i.FRAMEBUFFER,_.__webglFramebuffer),_.__webglDepthbuffer===void 0)_.__webglDepthbuffer=i.createRenderbuffer(),Ce(_.__webglDepthbuffer,b,!1);else{const H=b.stencilBuffer?i.DEPTH_STENCIL_ATTACHMENT:i.DEPTH_ATTACHMENT,B=_.__webglDepthbuffer;i.bindRenderbuffer(i.RENDERBUFFER,B),i.framebufferRenderbuffer(i.FRAMEBUFFER,H,i.RENDERBUFFER,B)}}t.bindFramebuffer(i.FRAMEBUFFER,null)}function Tt(b,_,z){const C=n.get(b);_!==void 0&&ge(C.__webglFramebuffer,b,b.texture,i.COLOR_ATTACHMENT0,i.TEXTURE_2D,0),z!==void 0&&Ge(b)}function I(b){const _=b.texture,z=n.get(b),C=n.get(_);b.addEventListener("dispose",R);const H=b.textures,B=b.isWebGLCubeRenderTarget===!0,ee=H.length>1;if(ee||(C.__webglTexture===void 0&&(C.__webglTexture=i.createTexture()),C.__version=_.version,a.memory.textures++),B){z.__webglFramebuffer=[];for(let j=0;j<6;j++)if(_.mipmaps&&_.mipmaps.length>0){z.__webglFramebuffer[j]=[];for(let ae=0;ae<_.mipmaps.length;ae++)z.__webglFramebuffer[j][ae]=i.createFramebuffer()}else z.__webglFramebuffer[j]=i.createFramebuffer()}else{if(_.mipmaps&&_.mipmaps.length>0){z.__webglFramebuffer=[];for(let j=0;j<_.mipmaps.length;j++)z.__webglFramebuffer[j]=i.createFramebuffer()}else z.__webglFramebuffer=i.createFramebuffer();if(ee)for(let j=0,ae=H.length;j<ae;j++){const ue=n.get(H[j]);ue.__webglTexture===void 0&&(ue.__webglTexture=i.createTexture(),a.memory.textures++)}if(b.samples>0&&_e(b)===!1){z.__webglMultisampledFramebuffer=i.createFramebuffer(),z.__webglColorRenderbuffer=[],t.bindFramebuffer(i.FRAMEBUFFER,z.__webglMultisampledFramebuffer);for(let j=0;j<H.length;j++){const ae=H[j];z.__webglColorRenderbuffer[j]=i.createRenderbuffer(),i.bindRenderbuffer(i.RENDERBUFFER,z.__webglColorRenderbuffer[j]);const ue=s.convert(ae.format,ae.colorSpace),Q=s.convert(ae.type),fe=S(ae.internalFormat,ue,Q,ae.colorSpace,b.isXRRenderTarget===!0),we=ot(b);i.renderbufferStorageMultisample(i.RENDERBUFFER,we,fe,b.width,b.height),i.framebufferRenderbuffer(i.FRAMEBUFFER,i.COLOR_ATTACHMENT0+j,i.RENDERBUFFER,z.__webglColorRenderbuffer[j])}i.bindRenderbuffer(i.RENDERBUFFER,null),b.depthBuffer&&(z.__webglDepthRenderbuffer=i.createRenderbuffer(),Ce(z.__webglDepthRenderbuffer,b,!0)),t.bindFramebuffer(i.FRAMEBUFFER,null)}}if(B){t.bindTexture(i.TEXTURE_CUBE_MAP,C.__webglTexture),Ue(i.TEXTURE_CUBE_MAP,_);for(let j=0;j<6;j++)if(_.mipmaps&&_.mipmaps.length>0)for(let ae=0;ae<_.mipmaps.length;ae++)ge(z.__webglFramebuffer[j][ae],b,_,i.COLOR_ATTACHMENT0,i.TEXTURE_CUBE_MAP_POSITIVE_X+j,ae);else ge(z.__webglFramebuffer[j],b,_,i.COLOR_ATTACHMENT0,i.TEXTURE_CUBE_MAP_POSITIVE_X+j,0);m(_)&&p(i.TEXTURE_CUBE_MAP),t.unbindTexture()}else if(ee){for(let j=0,ae=H.length;j<ae;j++){const ue=H[j],Q=n.get(ue);let fe=i.TEXTURE_2D;(b.isWebGL3DRenderTarget||b.isWebGLArrayRenderTarget)&&(fe=b.isWebGL3DRenderTarget?i.TEXTURE_3D:i.TEXTURE_2D_ARRAY),t.bindTexture(fe,Q.__webglTexture),Ue(fe,ue),ge(z.__webglFramebuffer,b,ue,i.COLOR_ATTACHMENT0+j,fe,0),m(ue)&&p(fe)}t.unbindTexture()}else{let j=i.TEXTURE_2D;if((b.isWebGL3DRenderTarget||b.isWebGLArrayRenderTarget)&&(j=b.isWebGL3DRenderTarget?i.TEXTURE_3D:i.TEXTURE_2D_ARRAY),t.bindTexture(j,C.__webglTexture),Ue(j,_),_.mipmaps&&_.mipmaps.length>0)for(let ae=0;ae<_.mipmaps.length;ae++)ge(z.__webglFramebuffer[ae],b,_,i.COLOR_ATTACHMENT0,j,ae);else ge(z.__webglFramebuffer,b,_,i.COLOR_ATTACHMENT0,j,0);m(_)&&p(j),t.unbindTexture()}b.depthBuffer&&Ge(b)}function it(b){const _=b.textures;for(let z=0,C=_.length;z<C;z++){const H=_[z];if(m(H)){const B=T(b),ee=n.get(H).__webglTexture;t.bindTexture(B,ee),p(B),t.unbindTexture()}}}const De=[],be=[];function ve(b){if(b.samples>0){if(_e(b)===!1){const _=b.textures,z=b.width,C=b.height;let H=i.COLOR_BUFFER_BIT;const B=b.stencilBuffer?i.DEPTH_STENCIL_ATTACHMENT:i.DEPTH_ATTACHMENT,ee=n.get(b),j=_.length>1;if(j)for(let ue=0;ue<_.length;ue++)t.bindFramebuffer(i.FRAMEBUFFER,ee.__webglMultisampledFramebuffer),i.framebufferRenderbuffer(i.FRAMEBUFFER,i.COLOR_ATTACHMENT0+ue,i.RENDERBUFFER,null),t.bindFramebuffer(i.FRAMEBUFFER,ee.__webglFramebuffer),i.framebufferTexture2D(i.DRAW_FRAMEBUFFER,i.COLOR_ATTACHMENT0+ue,i.TEXTURE_2D,null,0);t.bindFramebuffer(i.READ_FRAMEBUFFER,ee.__webglMultisampledFramebuffer);const ae=b.texture.mipmaps;ae&&ae.length>0?t.bindFramebuffer(i.DRAW_FRAMEBUFFER,ee.__webglFramebuffer[0]):t.bindFramebuffer(i.DRAW_FRAMEBUFFER,ee.__webglFramebuffer);for(let ue=0;ue<_.length;ue++){if(b.resolveDepthBuffer&&(b.depthBuffer&&(H|=i.DEPTH_BUFFER_BIT),b.stencilBuffer&&b.resolveStencilBuffer&&(H|=i.STENCIL_BUFFER_BIT)),j){i.framebufferRenderbuffer(i.READ_FRAMEBUFFER,i.COLOR_ATTACHMENT0,i.RENDERBUFFER,ee.__webglColorRenderbuffer[ue]);const Q=n.get(_[ue]).__webglTexture;i.framebufferTexture2D(i.DRAW_FRAMEBUFFER,i.COLOR_ATTACHMENT0,i.TEXTURE_2D,Q,0)}i.blitFramebuffer(0,0,z,C,0,0,z,C,H,i.NEAREST),c===!0&&(De.length=0,be.length=0,De.push(i.COLOR_ATTACHMENT0+ue),b.depthBuffer&&b.resolveDepthBuffer===!1&&(De.push(B),be.push(B),i.invalidateFramebuffer(i.DRAW_FRAMEBUFFER,be)),i.invalidateFramebuffer(i.READ_FRAMEBUFFER,De))}if(t.bindFramebuffer(i.READ_FRAMEBUFFER,null),t.bindFramebuffer(i.DRAW_FRAMEBUFFER,null),j)for(let ue=0;ue<_.length;ue++){t.bindFramebuffer(i.FRAMEBUFFER,ee.__webglMultisampledFramebuffer),i.framebufferRenderbuffer(i.FRAMEBUFFER,i.COLOR_ATTACHMENT0+ue,i.RENDERBUFFER,ee.__webglColorRenderbuffer[ue]);const Q=n.get(_[ue]).__webglTexture;t.bindFramebuffer(i.FRAMEBUFFER,ee.__webglFramebuffer),i.framebufferTexture2D(i.DRAW_FRAMEBUFFER,i.COLOR_ATTACHMENT0+ue,i.TEXTURE_2D,Q,0)}t.bindFramebuffer(i.DRAW_FRAMEBUFFER,ee.__webglMultisampledFramebuffer)}else if(b.depthBuffer&&b.resolveDepthBuffer===!1&&c){const _=b.stencilBuffer?i.DEPTH_STENCIL_ATTACHMENT:i.DEPTH_ATTACHMENT;i.invalidateFramebuffer(i.DRAW_FRAMEBUFFER,[_])}}}function ot(b){return Math.min(r.maxSamples,b.samples)}function _e(b){const _=n.get(b);return b.samples>0&&e.has("WEBGL_multisampled_render_to_texture")===!0&&_.__useRenderToTexture!==!1}function Oe(b){const _=a.render.frame;u.get(b)!==_&&(u.set(b,_),b.update())}function vt(b,_){const z=b.colorSpace,C=b.format,H=b.type;return b.isCompressedTexture===!0||b.isVideoTexture===!0||z!==Jt&&z!==Fi&&(Ze.getTransfer(z)===rt?(C!==En||H!==qn)&&console.warn("THREE.WebGLTextures: sRGB encoded textures have to use RGBAFormat and UnsignedByteType."):console.error("THREE.WebGLTextures: Unsupported texture color space:",z)),_}function dt(b){return typeof HTMLImageElement<"u"&&b instanceof HTMLImageElement?(l.width=b.naturalWidth||b.width,l.height=b.naturalHeight||b.height):typeof VideoFrame<"u"&&b instanceof VideoFrame?(l.width=b.displayWidth,l.height=b.displayHeight):(l.width=b.width,l.height=b.height),l}this.allocateTextureUnit=U,this.resetTextureUnits=G,this.setTexture2D=W,this.setTexture2DArray=X,this.setTexture3D=$,this.setTextureCube=Z,this.rebindTextures=Tt,this.setupRenderTarget=I,this.updateRenderTargetMipmap=it,this.updateMultisampleRenderTarget=ve,this.setupDepthRenderbuffer=Ge,this.setupFrameBufferTexture=ge,this.useMultisampledRTT=_e}function WE(i,e){function t(n,r=Fi){let s;const a=Ze.getTransfer(r);if(n===qn)return i.UNSIGNED_BYTE;if(n===Wl)return i.UNSIGNED_SHORT_4_4_4_4;if(n===Xl)return i.UNSIGNED_SHORT_5_5_5_1;if(n===Ih)return i.UNSIGNED_INT_5_9_9_9_REV;if(n===Ph)return i.UNSIGNED_INT_10F_11F_11F_REV;if(n===Rh)return i.BYTE;if(n===Ch)return i.SHORT;if(n===Vs)return i.UNSIGNED_SHORT;if(n===Vl)return i.INT;if(n===lr)return i.UNSIGNED_INT;if(n===Dn)return i.FLOAT;if(n===Ws)return i.HALF_FLOAT;if(n===Dh)return i.ALPHA;if(n===Lh)return i.RGB;if(n===En)return i.RGBA;if(n===Ys)return i.DEPTH_COMPONENT;if(n===js)return i.DEPTH_STENCIL;if(n===Yl)return i.RED;if(n===jl)return i.RED_INTEGER;if(n===Nh)return i.RG;if(n===Zl)return i.RG_INTEGER;if(n===ql)return i.RGBA_INTEGER;if(n===qa||n===Ja||n===Ka||n===Qa)if(a===rt)if(s=e.get("WEBGL_compressed_texture_s3tc_srgb"),s!==null){if(n===qa)return s.COMPRESSED_SRGB_S3TC_DXT1_EXT;if(n===Ja)return s.COMPRESSED_SRGB_ALPHA_S3TC_DXT1_EXT;if(n===Ka)return s.COMPRESSED_SRGB_ALPHA_S3TC_DXT3_EXT;if(n===Qa)return s.COMPRESSED_SRGB_ALPHA_S3TC_DXT5_EXT}else return null;else if(s=e.get("WEBGL_compressed_texture_s3tc"),s!==null){if(n===qa)return s.COMPRESSED_RGB_S3TC_DXT1_EXT;if(n===Ja)return s.COMPRESSED_RGBA_S3TC_DXT1_EXT;if(n===Ka)return s.COMPRESSED_RGBA_S3TC_DXT3_EXT;if(n===Qa)return s.COMPRESSED_RGBA_S3TC_DXT5_EXT}else return null;if(n===Jl||n===Kl||n===Ql||n===$l)if(s=e.get("WEBGL_compressed_texture_pvrtc"),s!==null){if(n===Jl)return s.COMPRESSED_RGB_PVRTC_4BPPV1_IMG;if(n===Kl)return s.COMPRESSED_RGB_PVRTC_2BPPV1_IMG;if(n===Ql)return s.COMPRESSED_RGBA_PVRTC_4BPPV1_IMG;if(n===$l)return s.COMPRESSED_RGBA_PVRTC_2BPPV1_IMG}else return null;if(n===ec||n===tc||n===nc)if(s=e.get("WEBGL_compressed_texture_etc"),s!==null){if(n===ec||n===tc)return a===rt?s.COMPRESSED_SRGB8_ETC2:s.COMPRESSED_RGB8_ETC2;if(n===nc)return a===rt?s.COMPRESSED_SRGB8_ALPHA8_ETC2_EAC:s.COMPRESSED_RGBA8_ETC2_EAC}else return null;if(n===ic||n===rc||n===sc||n===ac||n===oc||n===lc||n===cc||n===uc||n===fc||n===hc||n===dc||n===pc||n===mc||n===gc)if(s=e.get("WEBGL_compressed_texture_astc"),s!==null){if(n===ic)return a===rt?s.COMPRESSED_SRGB8_ALPHA8_ASTC_4x4_KHR:s.COMPRESSED_RGBA_ASTC_4x4_KHR;if(n===rc)return a===rt?s.COMPRESSED_SRGB8_ALPHA8_ASTC_5x4_KHR:s.COMPRESSED_RGBA_ASTC_5x4_KHR;if(n===sc)return a===rt?s.COMPRESSED_SRGB8_ALPHA8_ASTC_5x5_KHR:s.COMPRESSED_RGBA_ASTC_5x5_KHR;if(n===ac)return a===rt?s.COMPRESSED_SRGB8_ALPHA8_ASTC_6x5_KHR:s.COMPRESSED_RGBA_ASTC_6x5_KHR;if(n===oc)return a===rt?s.COMPRESSED_SRGB8_ALPHA8_ASTC_6x6_KHR:s.COMPRESSED_RGBA_ASTC_6x6_KHR;if(n===lc)return a===rt?s.COMPRESSED_SRGB8_ALPHA8_ASTC_8x5_KHR:s.COMPRESSED_RGBA_ASTC_8x5_KHR;if(n===cc)return a===rt?s.COMPRESSED_SRGB8_ALPHA8_ASTC_8x6_KHR:s.COMPRESSED_RGBA_ASTC_8x6_KHR;if(n===uc)return a===rt?s.COMPRESSED_SRGB8_ALPHA8_ASTC_8x8_KHR:s.COMPRESSED_RGBA_ASTC_8x8_KHR;if(n===fc)return a===rt?s.COMPRESSED_SRGB8_ALPHA8_ASTC_10x5_KHR:s.COMPRESSED_RGBA_ASTC_10x5_KHR;if(n===hc)return a===rt?s.COMPRESSED_SRGB8_ALPHA8_ASTC_10x6_KHR:s.COMPRESSED_RGBA_ASTC_10x6_KHR;if(n===dc)return a===rt?s.COMPRESSED_SRGB8_ALPHA8_ASTC_10x8_KHR:s.COMPRESSED_RGBA_ASTC_10x8_KHR;if(n===pc)return a===rt?s.COMPRESSED_SRGB8_ALPHA8_ASTC_10x10_KHR:s.COMPRESSED_RGBA_ASTC_10x10_KHR;if(n===mc)return a===rt?s.COMPRESSED_SRGB8_ALPHA8_ASTC_12x10_KHR:s.COMPRESSED_RGBA_ASTC_12x10_KHR;if(n===gc)return a===rt?s.COMPRESSED_SRGB8_ALPHA8_ASTC_12x12_KHR:s.COMPRESSED_RGBA_ASTC_12x12_KHR}else return null;if(n===vc||n===_c||n===xc)if(s=e.get("EXT_texture_compression_bptc"),s!==null){if(n===vc)return a===rt?s.COMPRESSED_SRGB_ALPHA_BPTC_UNORM_EXT:s.COMPRESSED_RGBA_BPTC_UNORM_EXT;if(n===_c)return s.COMPRESSED_RGB_BPTC_SIGNED_FLOAT_EXT;if(n===xc)return s.COMPRESSED_RGB_BPTC_UNSIGNED_FLOAT_EXT}else return null;if(n===Mc||n===Sc||n===Ec||n===yc)if(s=e.get("EXT_texture_compression_rgtc"),s!==null){if(n===Mc)return s.COMPRESSED_RED_RGTC1_EXT;if(n===Sc)return s.COMPRESSED_SIGNED_RED_RGTC1_EXT;if(n===Ec)return s.COMPRESSED_RED_GREEN_RGTC2_EXT;if(n===yc)return s.COMPRESSED_SIGNED_RED_GREEN_RGTC2_EXT}else return null;return n===Xs?i.UNSIGNED_INT_24_8:i[n]!==void 0?i[n]:null}return{convert:t}}const XE=`
void main() {

	gl_Position = vec4( position, 1.0 );

}`,YE=`
uniform sampler2DArray depthColor;
uniform float depthWidth;
uniform float depthHeight;

void main() {

	vec2 coord = vec2( gl_FragCoord.x / depthWidth, gl_FragCoord.y / depthHeight );

	if ( coord.x >= 1.0 ) {

		gl_FragDepth = texture( depthColor, vec3( coord.x - 1.0, coord.y, 1 ) ).r;

	} else {

		gl_FragDepth = texture( depthColor, vec3( coord.x, coord.y, 0 ) ).r;

	}

}`;class jE{constructor(){this.texture=null,this.mesh=null,this.depthNear=0,this.depthFar=0}init(e,t){if(this.texture===null){const n=new Ud(e.texture);(e.depthNear!==t.depthNear||e.depthFar!==t.depthFar)&&(this.depthNear=e.depthNear,this.depthFar=e.depthFar),this.texture=n}}getMesh(e){if(this.texture!==null&&this.mesh===null){const t=e.cameras[0].viewport,n=new Wi({vertexShader:XE,fragmentShader:YE,uniforms:{depthColor:{value:this.texture},depthWidth:{value:t.z},depthHeight:{value:t.w}}});this.mesh=new sn(new la(20,20),n)}return this.mesh}reset(){this.texture=null,this.mesh=null}getDepthTexture(){return this.texture}}class ZE extends Vr{constructor(e,t){super();const n=this;let r=null,s=1,a=null,o="local-floor",c=1,l=null,u=null,f=null,h=null,d=null,g=null;const v=typeof XRWebGLBinding<"u",m=new jE,p={},T=t.getContextAttributes();let S=null,x=null;const w=[],A=[],R=new Xe;let L=null;const E=new an;E.viewport=new Qe;const y=new an;y.viewport=new Qe;const P=[E,y],G=new z0;let U=null,k=null;this.cameraAutoUpdate=!0,this.enabled=!1,this.isPresenting=!1,this.getController=function(q){let K=w[q];return K===void 0&&(K=new qc,w[q]=K),K.getTargetRaySpace()},this.getControllerGrip=function(q){let K=w[q];return K===void 0&&(K=new qc,w[q]=K),K.getGripSpace()},this.getHand=function(q){let K=w[q];return K===void 0&&(K=new qc,w[q]=K),K.getHandSpace()};function W(q){const K=A.indexOf(q.inputSource);if(K===-1)return;const ge=w[K];ge!==void 0&&(ge.update(q.inputSource,q.frame,l||a),ge.dispatchEvent({type:q.type,data:q.inputSource}))}function X(){r.removeEventListener("select",W),r.removeEventListener("selectstart",W),r.removeEventListener("selectend",W),r.removeEventListener("squeeze",W),r.removeEventListener("squeezestart",W),r.removeEventListener("squeezeend",W),r.removeEventListener("end",X),r.removeEventListener("inputsourceschange",$);for(let q=0;q<w.length;q++){const K=A[q];K!==null&&(A[q]=null,w[q].disconnect(K))}U=null,k=null,m.reset();for(const q in p)delete p[q];e.setRenderTarget(S),d=null,h=null,f=null,r=null,x=null,Ve.stop(),n.isPresenting=!1,e.setPixelRatio(L),e.setSize(R.width,R.height,!1),n.dispatchEvent({type:"sessionend"})}this.setFramebufferScaleFactor=function(q){s=q,n.isPresenting===!0&&console.warn("THREE.WebXRManager: Cannot change framebuffer scale while presenting.")},this.setReferenceSpaceType=function(q){o=q,n.isPresenting===!0&&console.warn("THREE.WebXRManager: Cannot change reference space type while presenting.")},this.getReferenceSpace=function(){return l||a},this.setReferenceSpace=function(q){l=q},this.getBaseLayer=function(){return h!==null?h:d},this.getBinding=function(){return f===null&&v&&(f=new XRWebGLBinding(r,t)),f},this.getFrame=function(){return g},this.getSession=function(){return r},this.setSession=async function(q){if(r=q,r!==null){if(S=e.getRenderTarget(),r.addEventListener("select",W),r.addEventListener("selectstart",W),r.addEventListener("selectend",W),r.addEventListener("squeeze",W),r.addEventListener("squeezestart",W),r.addEventListener("squeezeend",W),r.addEventListener("end",X),r.addEventListener("inputsourceschange",$),T.xrCompatible!==!0&&await t.makeXRCompatible(),L=e.getPixelRatio(),e.getSize(R),v&&"createProjectionLayer"in XRWebGLBinding.prototype){let ge=null,Ce=null,Me=null;T.depth&&(Me=T.stencil?t.DEPTH24_STENCIL8:t.DEPTH_COMPONENT24,ge=T.stencil?js:Ys,Ce=T.stencil?Xs:lr);const Ge={colorFormat:t.RGBA8,depthFormat:Me,scaleFactor:s};f=this.getBinding(),h=f.createProjectionLayer(Ge),r.updateRenderState({layers:[h]}),e.setPixelRatio(1),e.setSize(h.textureWidth,h.textureHeight,!1),x=new cr(h.textureWidth,h.textureHeight,{format:En,type:qn,depthTexture:new Nd(h.textureWidth,h.textureHeight,Ce,void 0,void 0,void 0,void 0,void 0,void 0,ge),stencilBuffer:T.stencil,colorSpace:e.outputColorSpace,samples:T.antialias?4:0,resolveDepthBuffer:h.ignoreDepthValues===!1,resolveStencilBuffer:h.ignoreDepthValues===!1})}else{const ge={antialias:T.antialias,alpha:!0,depth:T.depth,stencil:T.stencil,framebufferScaleFactor:s};d=new XRWebGLLayer(r,t,ge),r.updateRenderState({baseLayer:d}),e.setPixelRatio(1),e.setSize(d.framebufferWidth,d.framebufferHeight,!1),x=new cr(d.framebufferWidth,d.framebufferHeight,{format:En,type:qn,colorSpace:e.outputColorSpace,stencilBuffer:T.stencil,resolveDepthBuffer:d.ignoreDepthValues===!1,resolveStencilBuffer:d.ignoreDepthValues===!1})}x.isXRRenderTarget=!0,this.setFoveation(c),l=null,a=await r.requestReferenceSpace(o),Ve.setContext(r),Ve.start(),n.isPresenting=!0,n.dispatchEvent({type:"sessionstart"})}},this.getEnvironmentBlendMode=function(){if(r!==null)return r.environmentBlendMode},this.getDepthTexture=function(){return m.getDepthTexture()};function $(q){for(let K=0;K<q.removed.length;K++){const ge=q.removed[K],Ce=A.indexOf(ge);Ce>=0&&(A[Ce]=null,w[Ce].disconnect(ge))}for(let K=0;K<q.added.length;K++){const ge=q.added[K];let Ce=A.indexOf(ge);if(Ce===-1){for(let Ge=0;Ge<w.length;Ge++)if(Ge>=A.length){A.push(ge),Ce=Ge;break}else if(A[Ge]===null){A[Ge]=ge,Ce=Ge;break}if(Ce===-1)break}const Me=w[Ce];Me&&Me.connect(ge)}}const Z=new N,oe=new N;function de(q,K,ge){Z.setFromMatrixPosition(K.matrixWorld),oe.setFromMatrixPosition(ge.matrixWorld);const Ce=Z.distanceTo(oe),Me=K.projectionMatrix.elements,Ge=ge.projectionMatrix.elements,Tt=Me[14]/(Me[10]-1),I=Me[14]/(Me[10]+1),it=(Me[9]+1)/Me[5],De=(Me[9]-1)/Me[5],be=(Me[8]-1)/Me[0],ve=(Ge[8]+1)/Ge[0],ot=Tt*be,_e=Tt*ve,Oe=Ce/(-be+ve),vt=Oe*-be;if(K.matrixWorld.decompose(q.position,q.quaternion,q.scale),q.translateX(vt),q.translateZ(Oe),q.matrixWorld.compose(q.position,q.quaternion,q.scale),q.matrixWorldInverse.copy(q.matrixWorld).invert(),Me[10]===-1)q.projectionMatrix.copy(K.projectionMatrix),q.projectionMatrixInverse.copy(K.projectionMatrixInverse);else{const dt=Tt+Oe,b=I+Oe,_=ot-vt,z=_e+(Ce-vt),C=it*I/b*dt,H=De*I/b*dt;q.projectionMatrix.makePerspective(_,z,C,H,dt,b),q.projectionMatrixInverse.copy(q.projectionMatrix).invert()}}function ye(q,K){K===null?q.matrixWorld.copy(q.matrix):q.matrixWorld.multiplyMatrices(K.matrixWorld,q.matrix),q.matrixWorldInverse.copy(q.matrixWorld).invert()}this.updateCamera=function(q){if(r===null)return;let K=q.near,ge=q.far;m.texture!==null&&(m.depthNear>0&&(K=m.depthNear),m.depthFar>0&&(ge=m.depthFar)),G.near=y.near=E.near=K,G.far=y.far=E.far=ge,(U!==G.near||k!==G.far)&&(r.updateRenderState({depthNear:G.near,depthFar:G.far}),U=G.near,k=G.far),G.layers.mask=q.layers.mask|6,E.layers.mask=G.layers.mask&3,y.layers.mask=G.layers.mask&5;const Ce=q.parent,Me=G.cameras;ye(G,Ce);for(let Ge=0;Ge<Me.length;Ge++)ye(Me[Ge],Ce);Me.length===2?de(G,E,y):G.projectionMatrix.copy(E.projectionMatrix),Ue(q,G,Ce)};function Ue(q,K,ge){ge===null?q.matrix.copy(K.matrixWorld):(q.matrix.copy(ge.matrixWorld),q.matrix.invert(),q.matrix.multiply(K.matrixWorld)),q.matrix.decompose(q.position,q.quaternion,q.scale),q.updateMatrixWorld(!0),q.projectionMatrix.copy(K.projectionMatrix),q.projectionMatrixInverse.copy(K.projectionMatrixInverse),q.isPerspectiveCamera&&(q.fov=Wr*2*Math.atan(1/q.projectionMatrix.elements[5]),q.zoom=1)}this.getCamera=function(){return G},this.getFoveation=function(){if(!(h===null&&d===null))return c},this.setFoveation=function(q){c=q,h!==null&&(h.fixedFoveation=q),d!==null&&d.fixedFoveation!==void 0&&(d.fixedFoveation=q)},this.hasDepthSensing=function(){return m.texture!==null},this.getDepthSensingMesh=function(){return m.getMesh(G)},this.getCameraTexture=function(q){return p[q]};let nt=null;function ct(q,K){if(u=K.getViewerPose(l||a),g=K,u!==null){const ge=u.views;d!==null&&(e.setRenderTargetFramebuffer(x,d.framebuffer),e.setRenderTarget(x));let Ce=!1;ge.length!==G.cameras.length&&(G.cameras.length=0,Ce=!0);for(let I=0;I<ge.length;I++){const it=ge[I];let De=null;if(d!==null)De=d.getViewport(it);else{const ve=f.getViewSubImage(h,it);De=ve.viewport,I===0&&(e.setRenderTargetTextures(x,ve.colorTexture,ve.depthStencilTexture),e.setRenderTarget(x))}let be=P[I];be===void 0&&(be=new an,be.layers.enable(I),be.viewport=new Qe,P[I]=be),be.matrix.fromArray(it.transform.matrix),be.matrix.decompose(be.position,be.quaternion,be.scale),be.projectionMatrix.fromArray(it.projectionMatrix),be.projectionMatrixInverse.copy(be.projectionMatrix).invert(),be.viewport.set(De.x,De.y,De.width,De.height),I===0&&(G.matrix.copy(be.matrix),G.matrix.decompose(G.position,G.quaternion,G.scale)),Ce===!0&&G.cameras.push(be)}const Me=r.enabledFeatures;if(Me&&Me.includes("depth-sensing")&&r.depthUsage=="gpu-optimized"&&v){f=n.getBinding();const I=f.getDepthInformation(ge[0]);I&&I.isValid&&I.texture&&m.init(I,r.renderState)}if(Me&&Me.includes("camera-access")&&v){e.state.unbindTexture(),f=n.getBinding();for(let I=0;I<ge.length;I++){const it=ge[I].camera;if(it){let De=p[it];De||(De=new Ud,p[it]=De);const be=f.getCameraImage(it);De.sourceTexture=be}}}}for(let ge=0;ge<w.length;ge++){const Ce=A[ge],Me=w[ge];Ce!==null&&Me!==void 0&&Me.update(Ce,K,l||a)}nt&&nt(q,K),K.detectedPlanes&&n.dispatchEvent({type:"planesdetected",data:K}),g=null}const Ve=new Xd;Ve.setAnimationLoop(ct),this.setAnimationLoop=function(q){nt=q},this.dispose=function(){}}}const xr=new Qn,qE=new Be;function JE(i,e){function t(m,p){m.matrixAutoUpdate===!0&&m.updateMatrix(),p.value.copy(m.matrix)}function n(m,p){p.color.getRGB(m.fogColor.value,fd(i)),p.isFog?(m.fogNear.value=p.near,m.fogFar.value=p.far):p.isFogExp2&&(m.fogDensity.value=p.density)}function r(m,p,T,S,x){p.isMeshBasicMaterial||p.isMeshLambertMaterial?s(m,p):p.isMeshToonMaterial?(s(m,p),f(m,p)):p.isMeshPhongMaterial?(s(m,p),u(m,p)):p.isMeshStandardMaterial?(s(m,p),h(m,p),p.isMeshPhysicalMaterial&&d(m,p,x)):p.isMeshMatcapMaterial?(s(m,p),g(m,p)):p.isMeshDepthMaterial?s(m,p):p.isMeshDistanceMaterial?(s(m,p),v(m,p)):p.isMeshNormalMaterial?s(m,p):p.isLineBasicMaterial?(a(m,p),p.isLineDashedMaterial&&o(m,p)):p.isPointsMaterial?c(m,p,T,S):p.isSpriteMaterial?l(m,p):p.isShadowMaterial?(m.color.value.copy(p.color),m.opacity.value=p.opacity):p.isShaderMaterial&&(p.uniformsNeedUpdate=!1)}function s(m,p){m.opacity.value=p.opacity,p.color&&m.diffuse.value.copy(p.color),p.emissive&&m.emissive.value.copy(p.emissive).multiplyScalar(p.emissiveIntensity),p.map&&(m.map.value=p.map,t(p.map,m.mapTransform)),p.alphaMap&&(m.alphaMap.value=p.alphaMap,t(p.alphaMap,m.alphaMapTransform)),p.bumpMap&&(m.bumpMap.value=p.bumpMap,t(p.bumpMap,m.bumpMapTransform),m.bumpScale.value=p.bumpScale,p.side===rn&&(m.bumpScale.value*=-1)),p.normalMap&&(m.normalMap.value=p.normalMap,t(p.normalMap,m.normalMapTransform),m.normalScale.value.copy(p.normalScale),p.side===rn&&m.normalScale.value.negate()),p.displacementMap&&(m.displacementMap.value=p.displacementMap,t(p.displacementMap,m.displacementMapTransform),m.displacementScale.value=p.displacementScale,m.displacementBias.value=p.displacementBias),p.emissiveMap&&(m.emissiveMap.value=p.emissiveMap,t(p.emissiveMap,m.emissiveMapTransform)),p.specularMap&&(m.specularMap.value=p.specularMap,t(p.specularMap,m.specularMapTransform)),p.alphaTest>0&&(m.alphaTest.value=p.alphaTest);const T=e.get(p),S=T.envMap,x=T.envMapRotation;S&&(m.envMap.value=S,xr.copy(x),xr.x*=-1,xr.y*=-1,xr.z*=-1,S.isCubeTexture&&S.isRenderTargetTexture===!1&&(xr.y*=-1,xr.z*=-1),m.envMapRotation.value.setFromMatrix4(qE.makeRotationFromEuler(xr)),m.flipEnvMap.value=S.isCubeTexture&&S.isRenderTargetTexture===!1?-1:1,m.reflectivity.value=p.reflectivity,m.ior.value=p.ior,m.refractionRatio.value=p.refractionRatio),p.lightMap&&(m.lightMap.value=p.lightMap,m.lightMapIntensity.value=p.lightMapIntensity,t(p.lightMap,m.lightMapTransform)),p.aoMap&&(m.aoMap.value=p.aoMap,m.aoMapIntensity.value=p.aoMapIntensity,t(p.aoMap,m.aoMapTransform))}function a(m,p){m.diffuse.value.copy(p.color),m.opacity.value=p.opacity,p.map&&(m.map.value=p.map,t(p.map,m.mapTransform))}function o(m,p){m.dashSize.value=p.dashSize,m.totalSize.value=p.dashSize+p.gapSize,m.scale.value=p.scale}function c(m,p,T,S){m.diffuse.value.copy(p.color),m.opacity.value=p.opacity,m.size.value=p.size*T,m.scale.value=S*.5,p.map&&(m.map.value=p.map,t(p.map,m.uvTransform)),p.alphaMap&&(m.alphaMap.value=p.alphaMap,t(p.alphaMap,m.alphaMapTransform)),p.alphaTest>0&&(m.alphaTest.value=p.alphaTest)}function l(m,p){m.diffuse.value.copy(p.color),m.opacity.value=p.opacity,m.rotation.value=p.rotation,p.map&&(m.map.value=p.map,t(p.map,m.mapTransform)),p.alphaMap&&(m.alphaMap.value=p.alphaMap,t(p.alphaMap,m.alphaMapTransform)),p.alphaTest>0&&(m.alphaTest.value=p.alphaTest)}function u(m,p){m.specular.value.copy(p.specular),m.shininess.value=Math.max(p.shininess,1e-4)}function f(m,p){p.gradientMap&&(m.gradientMap.value=p.gradientMap)}function h(m,p){m.metalness.value=p.metalness,p.metalnessMap&&(m.metalnessMap.value=p.metalnessMap,t(p.metalnessMap,m.metalnessMapTransform)),m.roughness.value=p.roughness,p.roughnessMap&&(m.roughnessMap.value=p.roughnessMap,t(p.roughnessMap,m.roughnessMapTransform)),p.envMap&&(m.envMapIntensity.value=p.envMapIntensity)}function d(m,p,T){m.ior.value=p.ior,p.sheen>0&&(m.sheenColor.value.copy(p.sheenColor).multiplyScalar(p.sheen),m.sheenRoughness.value=p.sheenRoughness,p.sheenColorMap&&(m.sheenColorMap.value=p.sheenColorMap,t(p.sheenColorMap,m.sheenColorMapTransform)),p.sheenRoughnessMap&&(m.sheenRoughnessMap.value=p.sheenRoughnessMap,t(p.sheenRoughnessMap,m.sheenRoughnessMapTransform))),p.clearcoat>0&&(m.clearcoat.value=p.clearcoat,m.clearcoatRoughness.value=p.clearcoatRoughness,p.clearcoatMap&&(m.clearcoatMap.value=p.clearcoatMap,t(p.clearcoatMap,m.clearcoatMapTransform)),p.clearcoatRoughnessMap&&(m.clearcoatRoughnessMap.value=p.clearcoatRoughnessMap,t(p.clearcoatRoughnessMap,m.clearcoatRoughnessMapTransform)),p.clearcoatNormalMap&&(m.clearcoatNormalMap.value=p.clearcoatNormalMap,t(p.clearcoatNormalMap,m.clearcoatNormalMapTransform),m.clearcoatNormalScale.value.copy(p.clearcoatNormalScale),p.side===rn&&m.clearcoatNormalScale.value.negate())),p.dispersion>0&&(m.dispersion.value=p.dispersion),p.iridescence>0&&(m.iridescence.value=p.iridescence,m.iridescenceIOR.value=p.iridescenceIOR,m.iridescenceThicknessMinimum.value=p.iridescenceThicknessRange[0],m.iridescenceThicknessMaximum.value=p.iridescenceThicknessRange[1],p.iridescenceMap&&(m.iridescenceMap.value=p.iridescenceMap,t(p.iridescenceMap,m.iridescenceMapTransform)),p.iridescenceThicknessMap&&(m.iridescenceThicknessMap.value=p.iridescenceThicknessMap,t(p.iridescenceThicknessMap,m.iridescenceThicknessMapTransform))),p.transmission>0&&(m.transmission.value=p.transmission,m.transmissionSamplerMap.value=T.texture,m.transmissionSamplerSize.value.set(T.width,T.height),p.transmissionMap&&(m.transmissionMap.value=p.transmissionMap,t(p.transmissionMap,m.transmissionMapTransform)),m.thickness.value=p.thickness,p.thicknessMap&&(m.thicknessMap.value=p.thicknessMap,t(p.thicknessMap,m.thicknessMapTransform)),m.attenuationDistance.value=p.attenuationDistance,m.attenuationColor.value.copy(p.attenuationColor)),p.anisotropy>0&&(m.anisotropyVector.value.set(p.anisotropy*Math.cos(p.anisotropyRotation),p.anisotropy*Math.sin(p.anisotropyRotation)),p.anisotropyMap&&(m.anisotropyMap.value=p.anisotropyMap,t(p.anisotropyMap,m.anisotropyMapTransform))),m.specularIntensity.value=p.specularIntensity,m.specularColor.value.copy(p.specularColor),p.specularColorMap&&(m.specularColorMap.value=p.specularColorMap,t(p.specularColorMap,m.specularColorMapTransform)),p.specularIntensityMap&&(m.specularIntensityMap.value=p.specularIntensityMap,t(p.specularIntensityMap,m.specularIntensityMapTransform))}function g(m,p){p.matcap&&(m.matcap.value=p.matcap)}function v(m,p){const T=e.get(p).light;m.referencePosition.value.setFromMatrixPosition(T.matrixWorld),m.nearDistance.value=T.shadow.camera.near,m.farDistance.value=T.shadow.camera.far}return{refreshFogUniforms:n,refreshMaterialUniforms:r}}function KE(i,e,t,n){let r={},s={},a=[];const o=i.getParameter(i.MAX_UNIFORM_BUFFER_BINDINGS);function c(T,S){const x=S.program;n.uniformBlockBinding(T,x)}function l(T,S){let x=r[T.id];x===void 0&&(g(T),x=u(T),r[T.id]=x,T.addEventListener("dispose",m));const w=S.program;n.updateUBOMapping(T,w);const A=e.render.frame;s[T.id]!==A&&(h(T),s[T.id]=A)}function u(T){const S=f();T.__bindingPointIndex=S;const x=i.createBuffer(),w=T.__size,A=T.usage;return i.bindBuffer(i.UNIFORM_BUFFER,x),i.bufferData(i.UNIFORM_BUFFER,w,A),i.bindBuffer(i.UNIFORM_BUFFER,null),i.bindBufferBase(i.UNIFORM_BUFFER,S,x),x}function f(){for(let T=0;T<o;T++)if(a.indexOf(T)===-1)return a.push(T),T;return console.error("THREE.WebGLRenderer: Maximum number of simultaneously usable uniforms groups reached."),0}function h(T){const S=r[T.id],x=T.uniforms,w=T.__cache;i.bindBuffer(i.UNIFORM_BUFFER,S);for(let A=0,R=x.length;A<R;A++){const L=Array.isArray(x[A])?x[A]:[x[A]];for(let E=0,y=L.length;E<y;E++){const P=L[E];if(d(P,A,E,w)===!0){const G=P.__offset,U=Array.isArray(P.value)?P.value:[P.value];let k=0;for(let W=0;W<U.length;W++){const X=U[W],$=v(X);typeof X=="number"||typeof X=="boolean"?(P.__data[0]=X,i.bufferSubData(i.UNIFORM_BUFFER,G+k,P.__data)):X.isMatrix3?(P.__data[0]=X.elements[0],P.__data[1]=X.elements[1],P.__data[2]=X.elements[2],P.__data[3]=0,P.__data[4]=X.elements[3],P.__data[5]=X.elements[4],P.__data[6]=X.elements[5],P.__data[7]=0,P.__data[8]=X.elements[6],P.__data[9]=X.elements[7],P.__data[10]=X.elements[8],P.__data[11]=0):(X.toArray(P.__data,k),k+=$.storage/Float32Array.BYTES_PER_ELEMENT)}i.bufferSubData(i.UNIFORM_BUFFER,G,P.__data)}}}i.bindBuffer(i.UNIFORM_BUFFER,null)}function d(T,S,x,w){const A=T.value,R=S+"_"+x;if(w[R]===void 0)return typeof A=="number"||typeof A=="boolean"?w[R]=A:w[R]=A.clone(),!0;{const L=w[R];if(typeof A=="number"||typeof A=="boolean"){if(L!==A)return w[R]=A,!0}else if(L.equals(A)===!1)return L.copy(A),!0}return!1}function g(T){const S=T.uniforms;let x=0;const w=16;for(let R=0,L=S.length;R<L;R++){const E=Array.isArray(S[R])?S[R]:[S[R]];for(let y=0,P=E.length;y<P;y++){const G=E[y],U=Array.isArray(G.value)?G.value:[G.value];for(let k=0,W=U.length;k<W;k++){const X=U[k],$=v(X),Z=x%w,oe=Z%$.boundary,de=Z+oe;x+=oe,de!==0&&w-de<$.storage&&(x+=w-de),G.__data=new Float32Array($.storage/Float32Array.BYTES_PER_ELEMENT),G.__offset=x,x+=$.storage}}}const A=x%w;return A>0&&(x+=w-A),T.__size=x,T.__cache={},this}function v(T){const S={boundary:0,storage:0};return typeof T=="number"||typeof T=="boolean"?(S.boundary=4,S.storage=4):T.isVector2?(S.boundary=8,S.storage=8):T.isVector3||T.isColor?(S.boundary=16,S.storage=12):T.isVector4?(S.boundary=16,S.storage=16):T.isMatrix3?(S.boundary=48,S.storage=48):T.isMatrix4?(S.boundary=64,S.storage=64):T.isTexture?console.warn("THREE.WebGLRenderer: Texture samplers can not be part of an uniforms group."):console.warn("THREE.WebGLRenderer: Unsupported uniform value type.",T),S}function m(T){const S=T.target;S.removeEventListener("dispose",m);const x=a.indexOf(S.__bindingPointIndex);a.splice(x,1),i.deleteBuffer(r[S.id]),delete r[S.id],delete s[S.id]}function p(){for(const T in r)i.deleteBuffer(r[T]);a=[],r={},s={}}return{bind:c,update:l,dispose:p}}class QE{constructor(e={}){const{canvas:t=P_(),context:n=null,depth:r=!0,stencil:s=!1,alpha:a=!1,antialias:o=!1,premultipliedAlpha:c=!0,preserveDrawingBuffer:l=!1,powerPreference:u="default",failIfMajorPerformanceCaveat:f=!1,reversedDepthBuffer:h=!1}=e;this.isWebGLRenderer=!0;let d;if(n!==null){if(typeof WebGLRenderingContext<"u"&&n instanceof WebGLRenderingContext)throw new Error("THREE.WebGLRenderer: WebGL 1 is not supported since r163.");d=n.getContextAttributes().alpha}else d=a;const g=new Uint32Array(4),v=new Int32Array(4);let m=null,p=null;const T=[],S=[];this.domElement=t,this.debug={checkShaderErrors:!0,onShaderError:null},this.autoClear=!0,this.autoClearColor=!0,this.autoClearDepth=!0,this.autoClearStencil=!0,this.sortObjects=!0,this.clippingPlanes=[],this.localClippingEnabled=!1,this.toneMapping=Ui,this.toneMappingExposure=1,this.transmissionResolutionScale=1;const x=this;let w=!1;this._outputColorSpace=Ft;let A=0,R=0,L=null,E=-1,y=null;const P=new Qe,G=new Qe;let U=null;const k=new Pe(0);let W=0,X=t.width,$=t.height,Z=1,oe=null,de=null;const ye=new Qe(0,0,X,$),Ue=new Qe(0,0,X,$);let nt=!1;const ct=new nu;let Ve=!1,q=!1;const K=new Be,ge=new N,Ce=new Qe,Me={background:null,fog:null,environment:null,overrideMaterial:null,isScene:!0};let Ge=!1;function Tt(){return L===null?Z:1}let I=n;function it(M,O){return t.getContext(M,O)}try{const M={alpha:!0,depth:r,stencil:s,antialias:o,premultipliedAlpha:c,preserveDrawingBuffer:l,powerPreference:u,failIfMajorPerformanceCaveat:f};if("setAttribute"in t&&t.setAttribute("data-engine",`three.js r${Pl}`),t.addEventListener("webglcontextlost",se,!1),t.addEventListener("webglcontextrestored",pe,!1),t.addEventListener("webglcontextcreationerror",te,!1),I===null){const O="webgl2";if(I=it(O,M),I===null)throw it(O)?new Error("Error creating WebGL context with your selected attributes."):new Error("Error creating WebGL context.")}}catch(M){throw console.error("THREE.WebGLRenderer: "+M.message),M}let De,be,ve,ot,_e,Oe,vt,dt,b,_,z,C,H,B,ee,j,ae,ue,Q,fe,we,Ee,le,Le;function D(){De=new lS(I),De.init(),Ee=new WE(I,De),be=new tS(I,De,e,Ee),ve=new GE(I,De),be.reversedDepthBuffer&&h&&ve.buffers.depth.setReversed(!0),ot=new fS(I),_e=new CE,Oe=new VE(I,De,ve,_e,be,Ee,ot),vt=new iS(x),dt=new oS(x),b=new K0(I),le=new $M(I,b),_=new cS(I,b,ot,le),z=new dS(I,_,b,ot),Q=new hS(I,be,Oe),j=new nS(_e),C=new RE(x,vt,dt,De,be,le,j),H=new JE(x,_e),B=new PE,ee=new FE(De),ue=new QM(x,vt,dt,ve,z,d,c),ae=new zE(x,z,be),Le=new KE(I,ot,be,ve),fe=new eS(I,De,ot),we=new uS(I,De,ot),ot.programs=C.programs,x.capabilities=be,x.extensions=De,x.properties=_e,x.renderLists=B,x.shadowMap=ae,x.state=ve,x.info=ot}D();const ne=new ZE(x,I);this.xr=ne,this.getContext=function(){return I},this.getContextAttributes=function(){return I.getContextAttributes()},this.forceContextLoss=function(){const M=De.get("WEBGL_lose_context");M&&M.loseContext()},this.forceContextRestore=function(){const M=De.get("WEBGL_lose_context");M&&M.restoreContext()},this.getPixelRatio=function(){return Z},this.setPixelRatio=function(M){M!==void 0&&(Z=M,this.setSize(X,$,!1))},this.getSize=function(M){return M.set(X,$)},this.setSize=function(M,O,V=!0){if(ne.isPresenting){console.warn("THREE.WebGLRenderer: Can't change size while VR device is presenting.");return}X=M,$=O,t.width=Math.floor(M*Z),t.height=Math.floor(O*Z),V===!0&&(t.style.width=M+"px",t.style.height=O+"px"),this.setViewport(0,0,M,O)},this.getDrawingBufferSize=function(M){return M.set(X*Z,$*Z).floor()},this.setDrawingBufferSize=function(M,O,V){X=M,$=O,Z=V,t.width=Math.floor(M*V),t.height=Math.floor(O*V),this.setViewport(0,0,M,O)},this.getCurrentViewport=function(M){return M.copy(P)},this.getViewport=function(M){return M.copy(ye)},this.setViewport=function(M,O,V,Y){M.isVector4?ye.set(M.x,M.y,M.z,M.w):ye.set(M,O,V,Y),ve.viewport(P.copy(ye).multiplyScalar(Z).round())},this.getScissor=function(M){return M.copy(Ue)},this.setScissor=function(M,O,V,Y){M.isVector4?Ue.set(M.x,M.y,M.z,M.w):Ue.set(M,O,V,Y),ve.scissor(G.copy(Ue).multiplyScalar(Z).round())},this.getScissorTest=function(){return nt},this.setScissorTest=function(M){ve.setScissorTest(nt=M)},this.setOpaqueSort=function(M){oe=M},this.setTransparentSort=function(M){de=M},this.getClearColor=function(M){return M.copy(ue.getClearColor())},this.setClearColor=function(){ue.setClearColor(...arguments)},this.getClearAlpha=function(){return ue.getClearAlpha()},this.setClearAlpha=function(){ue.setClearAlpha(...arguments)},this.clear=function(M=!0,O=!0,V=!0){let Y=0;if(M){let F=!1;if(L!==null){const ie=L.texture.format;F=ie===ql||ie===Zl||ie===jl}if(F){const ie=L.texture.type,he=ie===qn||ie===lr||ie===Vs||ie===Xs||ie===Wl||ie===Xl,xe=ue.getClearColor(),me=ue.getClearAlpha(),Re=xe.r,Ie=xe.g,Te=xe.b;he?(g[0]=Re,g[1]=Ie,g[2]=Te,g[3]=me,I.clearBufferuiv(I.COLOR,0,g)):(v[0]=Re,v[1]=Ie,v[2]=Te,v[3]=me,I.clearBufferiv(I.COLOR,0,v))}else Y|=I.COLOR_BUFFER_BIT}O&&(Y|=I.DEPTH_BUFFER_BIT),V&&(Y|=I.STENCIL_BUFFER_BIT,this.state.buffers.stencil.setMask(4294967295)),I.clear(Y)},this.clearColor=function(){this.clear(!0,!1,!1)},this.clearDepth=function(){this.clear(!1,!0,!1)},this.clearStencil=function(){this.clear(!1,!1,!0)},this.dispose=function(){t.removeEventListener("webglcontextlost",se,!1),t.removeEventListener("webglcontextrestored",pe,!1),t.removeEventListener("webglcontextcreationerror",te,!1),ue.dispose(),B.dispose(),ee.dispose(),_e.dispose(),vt.dispose(),dt.dispose(),z.dispose(),le.dispose(),Le.dispose(),C.dispose(),ne.dispose(),ne.removeEventListener("sessionstart",ii),ne.removeEventListener("sessionend",Rp),Sr.stop()};function se(M){M.preventDefault(),console.log("THREE.WebGLRenderer: Context Lost."),w=!0}function pe(){console.log("THREE.WebGLRenderer: Context Restored."),w=!1;const M=ot.autoReset,O=ae.enabled,V=ae.autoUpdate,Y=ae.needsUpdate,F=ae.type;D(),ot.autoReset=M,ae.enabled=O,ae.autoUpdate=V,ae.needsUpdate=Y,ae.type=F}function te(M){console.error("THREE.WebGLRenderer: A WebGL context could not be created. Reason: ",M.statusMessage)}function J(M){const O=M.target;O.removeEventListener("dispose",J),Se(O)}function Se(M){Ne(M),_e.remove(M)}function Ne(M){const O=_e.get(M).programs;O!==void 0&&(O.forEach(function(V){C.releaseProgram(V)}),M.isShaderMaterial&&C.releaseShaderCache(M))}this.renderBufferDirect=function(M,O,V,Y,F,ie){O===null&&(O=Me);const he=F.isMesh&&F.matrixWorld.determinant()<0,xe=Jy(M,O,V,Y,F);ve.setMaterial(Y,he);let me=V.index,Re=1;if(Y.wireframe===!0){if(me=_.getWireframeAttribute(V),me===void 0)return;Re=2}const Ie=V.drawRange,Te=V.attributes.position;let We=Ie.start*Re,st=(Ie.start+Ie.count)*Re;ie!==null&&(We=Math.max(We,ie.start*Re),st=Math.min(st,(ie.start+ie.count)*Re)),me!==null?(We=Math.max(We,0),st=Math.min(st,me.count)):Te!=null&&(We=Math.max(We,0),st=Math.min(st,Te.count));const _t=st-We;if(_t<0||_t===1/0)return;le.setup(F,Y,xe,V,me);let ft,lt=fe;if(me!==null&&(ft=b.get(me),lt=we,lt.setIndex(ft)),F.isMesh)Y.wireframe===!0?(ve.setLineWidth(Y.wireframeLinewidth*Tt()),lt.setMode(I.LINES)):lt.setMode(I.TRIANGLES);else if(F.isLine){let Ae=Y.linewidth;Ae===void 0&&(Ae=1),ve.setLineWidth(Ae*Tt()),F.isLineSegments?lt.setMode(I.LINES):F.isLineLoop?lt.setMode(I.LINE_LOOP):lt.setMode(I.LINE_STRIP)}else F.isPoints?lt.setMode(I.POINTS):F.isSprite&&lt.setMode(I.TRIANGLES);if(F.isBatchedMesh)if(F._multiDrawInstances!==null)$s("THREE.WebGLRenderer: renderMultiDrawInstances has been deprecated and will be removed in r184. Append to renderMultiDraw arguments and use indirection."),lt.renderMultiDrawInstances(F._multiDrawStarts,F._multiDrawCounts,F._multiDrawCount,F._multiDrawInstances);else if(De.get("WEBGL_multi_draw"))lt.renderMultiDraw(F._multiDrawStarts,F._multiDrawCounts,F._multiDrawCount);else{const Ae=F._multiDrawStarts,mt=F._multiDrawCounts,Ke=F._multiDrawCount,mn=me?b.get(me).bytesPerElement:1,xs=_e.get(Y).currentProgram.getUniforms();for(let gn=0;gn<Ke;gn++)xs.setValue(I,"_gl_DrawID",gn),lt.render(Ae[gn]/mn,mt[gn])}else if(F.isInstancedMesh)lt.renderInstances(We,_t,F.count);else if(V.isInstancedBufferGeometry){const Ae=V._maxInstanceCount!==void 0?V._maxInstanceCount:1/0,mt=Math.min(V.instanceCount,Ae);lt.renderInstances(We,_t,mt)}else lt.render(We,_t)};function ut(M,O,V){M.transparent===!0&&M.side===Zn&&M.forceSinglePass===!1?(M.side=rn,M.needsUpdate=!0,ko(M,O,V),M.side=di,M.needsUpdate=!0,ko(M,O,V),M.side=Zn):ko(M,O,V)}this.compile=function(M,O,V=null){V===null&&(V=M),p=ee.get(V),p.init(O),S.push(p),V.traverseVisible(function(F){F.isLight&&F.layers.test(O.layers)&&(p.pushLight(F),F.castShadow&&p.pushShadow(F))}),M!==V&&M.traverseVisible(function(F){F.isLight&&F.layers.test(O.layers)&&(p.pushLight(F),F.castShadow&&p.pushShadow(F))}),p.setupLights();const Y=new Set;return M.traverse(function(F){if(!(F.isMesh||F.isPoints||F.isLine||F.isSprite))return;const ie=F.material;if(ie)if(Array.isArray(ie))for(let he=0;he<ie.length;he++){const xe=ie[he];ut(xe,V,F),Y.add(xe)}else ut(ie,V,F),Y.add(ie)}),p=S.pop(),Y},this.compileAsync=function(M,O,V=null){const Y=this.compile(M,O,V);return new Promise(F=>{function ie(){if(Y.forEach(function(he){_e.get(he).currentProgram.isReady()&&Y.delete(he)}),Y.size===0){F(M);return}setTimeout(ie,10)}De.get("KHR_parallel_shader_compile")!==null?ie():setTimeout(ie,10)})};let $e=null;function bi(M){$e&&$e(M)}function ii(){Sr.stop()}function Rp(){Sr.start()}const Sr=new Xd;Sr.setAnimationLoop(bi),typeof self<"u"&&Sr.setContext(self),this.setAnimationLoop=function(M){$e=M,ne.setAnimationLoop(M),M===null?Sr.stop():Sr.start()},ne.addEventListener("sessionstart",ii),ne.addEventListener("sessionend",Rp),this.render=function(M,O){if(O!==void 0&&O.isCamera!==!0){console.error("THREE.WebGLRenderer.render: camera is not an instance of THREE.Camera.");return}if(w===!0)return;if(M.matrixWorldAutoUpdate===!0&&M.updateMatrixWorld(),O.parent===null&&O.matrixWorldAutoUpdate===!0&&O.updateMatrixWorld(),ne.enabled===!0&&ne.isPresenting===!0&&(ne.cameraAutoUpdate===!0&&ne.updateCamera(O),O=ne.getCamera()),M.isScene===!0&&M.onBeforeRender(x,M,O,L),p=ee.get(M,S.length),p.init(O),S.push(p),K.multiplyMatrices(O.projectionMatrix,O.matrixWorldInverse),ct.setFromProjectionMatrix(K,Jn,O.reversedDepth),q=this.localClippingEnabled,Ve=j.init(this.clippingPlanes,q),m=B.get(M,T.length),m.init(),T.push(m),ne.enabled===!0&&ne.isPresenting===!0){const ie=x.xr.getDepthSensingMesh();ie!==null&&Au(ie,O,-1/0,x.sortObjects)}Au(M,O,0,x.sortObjects),m.finish(),x.sortObjects===!0&&m.sort(oe,de),Ge=ne.enabled===!1||ne.isPresenting===!1||ne.hasDepthSensing()===!1,Ge&&ue.addToRenderList(m,M),this.info.render.frame++,Ve===!0&&j.beginShadows();const V=p.state.shadowsArray;ae.render(V,M,O),Ve===!0&&j.endShadows(),this.info.autoReset===!0&&this.info.reset();const Y=m.opaque,F=m.transmissive;if(p.setupLights(),O.isArrayCamera){const ie=O.cameras;if(F.length>0)for(let he=0,xe=ie.length;he<xe;he++){const me=ie[he];Ip(Y,F,M,me)}Ge&&ue.render(M);for(let he=0,xe=ie.length;he<xe;he++){const me=ie[he];Cp(m,M,me,me.viewport)}}else F.length>0&&Ip(Y,F,M,O),Ge&&ue.render(M),Cp(m,M,O);L!==null&&R===0&&(Oe.updateMultisampleRenderTarget(L),Oe.updateRenderTargetMipmap(L)),M.isScene===!0&&M.onAfterRender(x,M,O),le.resetDefaultState(),E=-1,y=null,S.pop(),S.length>0?(p=S[S.length-1],Ve===!0&&j.setGlobalState(x.clippingPlanes,p.state.camera)):p=null,T.pop(),T.length>0?m=T[T.length-1]:m=null};function Au(M,O,V,Y){if(M.visible===!1)return;if(M.layers.test(O.layers)){if(M.isGroup)V=M.renderOrder;else if(M.isLOD)M.autoUpdate===!0&&M.update(O);else if(M.isLight)p.pushLight(M),M.castShadow&&p.pushShadow(M);else if(M.isSprite){if(!M.frustumCulled||ct.intersectsSprite(M)){Y&&Ce.setFromMatrixPosition(M.matrixWorld).applyMatrix4(K);const he=z.update(M),xe=M.material;xe.visible&&m.push(M,he,xe,V,Ce.z,null)}}else if((M.isMesh||M.isLine||M.isPoints)&&(!M.frustumCulled||ct.intersectsObject(M))){const he=z.update(M),xe=M.material;if(Y&&(M.boundingSphere!==void 0?(M.boundingSphere===null&&M.computeBoundingSphere(),Ce.copy(M.boundingSphere.center)):(he.boundingSphere===null&&he.computeBoundingSphere(),Ce.copy(he.boundingSphere.center)),Ce.applyMatrix4(M.matrixWorld).applyMatrix4(K)),Array.isArray(xe)){const me=he.groups;for(let Re=0,Ie=me.length;Re<Ie;Re++){const Te=me[Re],We=xe[Te.materialIndex];We&&We.visible&&m.push(M,he,We,V,Ce.z,Te)}}else xe.visible&&m.push(M,he,xe,V,Ce.z,null)}}const ie=M.children;for(let he=0,xe=ie.length;he<xe;he++)Au(ie[he],O,V,Y)}function Cp(M,O,V,Y){const F=M.opaque,ie=M.transmissive,he=M.transparent;p.setupLightsView(V),Ve===!0&&j.setGlobalState(x.clippingPlanes,V),Y&&ve.viewport(P.copy(Y)),F.length>0&&Bo(F,O,V),ie.length>0&&Bo(ie,O,V),he.length>0&&Bo(he,O,V),ve.buffers.depth.setTest(!0),ve.buffers.depth.setMask(!0),ve.buffers.color.setMask(!0),ve.setPolygonOffset(!1)}function Ip(M,O,V,Y){if((V.isScene===!0?V.overrideMaterial:null)!==null)return;p.state.transmissionRenderTarget[Y.id]===void 0&&(p.state.transmissionRenderTarget[Y.id]=new cr(1,1,{generateMipmaps:!0,type:De.has("EXT_color_buffer_half_float")||De.has("EXT_color_buffer_float")?Ws:qn,minFilter:pi,samples:4,stencilBuffer:s,resolveDepthBuffer:!1,resolveStencilBuffer:!1,colorSpace:Ze.workingColorSpace}));const ie=p.state.transmissionRenderTarget[Y.id],he=Y.viewport||P;ie.setSize(he.z*x.transmissionResolutionScale,he.w*x.transmissionResolutionScale);const xe=x.getRenderTarget(),me=x.getActiveCubeFace(),Re=x.getActiveMipmapLevel();x.setRenderTarget(ie),x.getClearColor(k),W=x.getClearAlpha(),W<1&&x.setClearColor(16777215,.5),x.clear(),Ge&&ue.render(V);const Ie=x.toneMapping;x.toneMapping=Ui;const Te=Y.viewport;if(Y.viewport!==void 0&&(Y.viewport=void 0),p.setupLightsView(Y),Ve===!0&&j.setGlobalState(x.clippingPlanes,Y),Bo(M,V,Y),Oe.updateMultisampleRenderTarget(ie),Oe.updateRenderTargetMipmap(ie),De.has("WEBGL_multisampled_render_to_texture")===!1){let We=!1;for(let st=0,_t=O.length;st<_t;st++){const ft=O[st],lt=ft.object,Ae=ft.geometry,mt=ft.material,Ke=ft.group;if(mt.side===Zn&&lt.layers.test(Y.layers)){const mn=mt.side;mt.side=rn,mt.needsUpdate=!0,Pp(lt,V,Y,Ae,mt,Ke),mt.side=mn,mt.needsUpdate=!0,We=!0}}We===!0&&(Oe.updateMultisampleRenderTarget(ie),Oe.updateRenderTargetMipmap(ie))}x.setRenderTarget(xe,me,Re),x.setClearColor(k,W),Te!==void 0&&(Y.viewport=Te),x.toneMapping=Ie}function Bo(M,O,V){const Y=O.isScene===!0?O.overrideMaterial:null;for(let F=0,ie=M.length;F<ie;F++){const he=M[F],xe=he.object,me=he.geometry,Re=he.group;let Ie=he.material;Ie.allowOverride===!0&&Y!==null&&(Ie=Y),xe.layers.test(V.layers)&&Pp(xe,O,V,me,Ie,Re)}}function Pp(M,O,V,Y,F,ie){M.onBeforeRender(x,O,V,Y,F,ie),M.modelViewMatrix.multiplyMatrices(V.matrixWorldInverse,M.matrixWorld),M.normalMatrix.getNormalMatrix(M.modelViewMatrix),F.onBeforeRender(x,O,V,Y,M,ie),F.transparent===!0&&F.side===Zn&&F.forceSinglePass===!1?(F.side=rn,F.needsUpdate=!0,x.renderBufferDirect(V,O,Y,F,M,ie),F.side=di,F.needsUpdate=!0,x.renderBufferDirect(V,O,Y,F,M,ie),F.side=Zn):x.renderBufferDirect(V,O,Y,F,M,ie),M.onAfterRender(x,O,V,Y,F,ie)}function ko(M,O,V){O.isScene!==!0&&(O=Me);const Y=_e.get(M),F=p.state.lights,ie=p.state.shadowsArray,he=F.state.version,xe=C.getParameters(M,F.state,ie,O,V),me=C.getProgramCacheKey(xe);let Re=Y.programs;Y.environment=M.isMeshStandardMaterial?O.environment:null,Y.fog=O.fog,Y.envMap=(M.isMeshStandardMaterial?dt:vt).get(M.envMap||Y.environment),Y.envMapRotation=Y.environment!==null&&M.envMap===null?O.environmentRotation:M.envMapRotation,Re===void 0&&(M.addEventListener("dispose",J),Re=new Map,Y.programs=Re);let Ie=Re.get(me);if(Ie!==void 0){if(Y.currentProgram===Ie&&Y.lightsStateVersion===he)return Lp(M,xe),Ie}else xe.uniforms=C.getUniforms(M),M.onBeforeCompile(xe,x),Ie=C.acquireProgram(xe,me),Re.set(me,Ie),Y.uniforms=xe.uniforms;const Te=Y.uniforms;return(!M.isShaderMaterial&&!M.isRawShaderMaterial||M.clipping===!0)&&(Te.clippingPlanes=j.uniform),Lp(M,xe),Y.needsLights=Qy(M),Y.lightsStateVersion=he,Y.needsLights&&(Te.ambientLightColor.value=F.state.ambient,Te.lightProbe.value=F.state.probe,Te.directionalLights.value=F.state.directional,Te.directionalLightShadows.value=F.state.directionalShadow,Te.spotLights.value=F.state.spot,Te.spotLightShadows.value=F.state.spotShadow,Te.rectAreaLights.value=F.state.rectArea,Te.ltc_1.value=F.state.rectAreaLTC1,Te.ltc_2.value=F.state.rectAreaLTC2,Te.pointLights.value=F.state.point,Te.pointLightShadows.value=F.state.pointShadow,Te.hemisphereLights.value=F.state.hemi,Te.directionalShadowMap.value=F.state.directionalShadowMap,Te.directionalShadowMatrix.value=F.state.directionalShadowMatrix,Te.spotShadowMap.value=F.state.spotShadowMap,Te.spotLightMatrix.value=F.state.spotLightMatrix,Te.spotLightMap.value=F.state.spotLightMap,Te.pointShadowMap.value=F.state.pointShadowMap,Te.pointShadowMatrix.value=F.state.pointShadowMatrix),Y.currentProgram=Ie,Y.uniformsList=null,Ie}function Dp(M){if(M.uniformsList===null){const O=M.currentProgram.getUniforms();M.uniformsList=Uo.seqWithValue(O.seq,M.uniforms)}return M.uniformsList}function Lp(M,O){const V=_e.get(M);V.outputColorSpace=O.outputColorSpace,V.batching=O.batching,V.batchingColor=O.batchingColor,V.instancing=O.instancing,V.instancingColor=O.instancingColor,V.instancingMorph=O.instancingMorph,V.skinning=O.skinning,V.morphTargets=O.morphTargets,V.morphNormals=O.morphNormals,V.morphColors=O.morphColors,V.morphTargetsCount=O.morphTargetsCount,V.numClippingPlanes=O.numClippingPlanes,V.numIntersection=O.numClipIntersection,V.vertexAlphas=O.vertexAlphas,V.vertexTangents=O.vertexTangents,V.toneMapping=O.toneMapping}function Jy(M,O,V,Y,F){O.isScene!==!0&&(O=Me),Oe.resetTextureUnits();const ie=O.fog,he=Y.isMeshStandardMaterial?O.environment:null,xe=L===null?x.outputColorSpace:L.isXRRenderTarget===!0?L.texture.colorSpace:Jt,me=(Y.isMeshStandardMaterial?dt:vt).get(Y.envMap||he),Re=Y.vertexColors===!0&&!!V.attributes.color&&V.attributes.color.itemSize===4,Ie=!!V.attributes.tangent&&(!!Y.normalMap||Y.anisotropy>0),Te=!!V.morphAttributes.position,We=!!V.morphAttributes.normal,st=!!V.morphAttributes.color;let _t=Ui;Y.toneMapped&&(L===null||L.isXRRenderTarget===!0)&&(_t=x.toneMapping);const ft=V.morphAttributes.position||V.morphAttributes.normal||V.morphAttributes.color,lt=ft!==void 0?ft.length:0,Ae=_e.get(Y),mt=p.state.lights;if(Ve===!0&&(q===!0||M!==y)){const en=M===y&&Y.id===E;j.setState(Y,M,en)}let Ke=!1;Y.version===Ae.__version?(Ae.needsLights&&Ae.lightsStateVersion!==mt.state.version||Ae.outputColorSpace!==xe||F.isBatchedMesh&&Ae.batching===!1||!F.isBatchedMesh&&Ae.batching===!0||F.isBatchedMesh&&Ae.batchingColor===!0&&F.colorTexture===null||F.isBatchedMesh&&Ae.batchingColor===!1&&F.colorTexture!==null||F.isInstancedMesh&&Ae.instancing===!1||!F.isInstancedMesh&&Ae.instancing===!0||F.isSkinnedMesh&&Ae.skinning===!1||!F.isSkinnedMesh&&Ae.skinning===!0||F.isInstancedMesh&&Ae.instancingColor===!0&&F.instanceColor===null||F.isInstancedMesh&&Ae.instancingColor===!1&&F.instanceColor!==null||F.isInstancedMesh&&Ae.instancingMorph===!0&&F.morphTexture===null||F.isInstancedMesh&&Ae.instancingMorph===!1&&F.morphTexture!==null||Ae.envMap!==me||Y.fog===!0&&Ae.fog!==ie||Ae.numClippingPlanes!==void 0&&(Ae.numClippingPlanes!==j.numPlanes||Ae.numIntersection!==j.numIntersection)||Ae.vertexAlphas!==Re||Ae.vertexTangents!==Ie||Ae.morphTargets!==Te||Ae.morphNormals!==We||Ae.morphColors!==st||Ae.toneMapping!==_t||Ae.morphTargetsCount!==lt)&&(Ke=!0):(Ke=!0,Ae.__version=Y.version);let mn=Ae.currentProgram;Ke===!0&&(mn=ko(Y,O,F));let xs=!1,gn=!1,ma=!1;const gt=mn.getUniforms(),An=Ae.uniforms;if(ve.useProgram(mn.program)&&(xs=!0,gn=!0,ma=!0),Y.id!==E&&(E=Y.id,gn=!0),xs||y!==M){ve.buffers.depth.getReversed()&&M.reversedDepth!==!0&&(M._reversedDepth=!0,M.updateProjectionMatrix()),gt.setValue(I,"projectionMatrix",M.projectionMatrix),gt.setValue(I,"viewMatrix",M.matrixWorldInverse);const on=gt.map.cameraPosition;on!==void 0&&on.setValue(I,ge.setFromMatrixPosition(M.matrixWorld)),be.logarithmicDepthBuffer&&gt.setValue(I,"logDepthBufFC",2/(Math.log(M.far+1)/Math.LN2)),(Y.isMeshPhongMaterial||Y.isMeshToonMaterial||Y.isMeshLambertMaterial||Y.isMeshBasicMaterial||Y.isMeshStandardMaterial||Y.isShaderMaterial)&&gt.setValue(I,"isOrthographic",M.isOrthographicCamera===!0),y!==M&&(y=M,gn=!0,ma=!0)}if(F.isSkinnedMesh){gt.setOptional(I,F,"bindMatrix"),gt.setOptional(I,F,"bindMatrixInverse");const en=F.skeleton;en&&(en.boneTexture===null&&en.computeBoneTexture(),gt.setValue(I,"boneTexture",en.boneTexture,Oe))}F.isBatchedMesh&&(gt.setOptional(I,F,"batchingTexture"),gt.setValue(I,"batchingTexture",F._matricesTexture,Oe),gt.setOptional(I,F,"batchingIdTexture"),gt.setValue(I,"batchingIdTexture",F._indirectTexture,Oe),gt.setOptional(I,F,"batchingColorTexture"),F._colorsTexture!==null&&gt.setValue(I,"batchingColorTexture",F._colorsTexture,Oe));const bn=V.morphAttributes;if((bn.position!==void 0||bn.normal!==void 0||bn.color!==void 0)&&Q.update(F,V,mn),(gn||Ae.receiveShadow!==F.receiveShadow)&&(Ae.receiveShadow=F.receiveShadow,gt.setValue(I,"receiveShadow",F.receiveShadow)),Y.isMeshGouraudMaterial&&Y.envMap!==null&&(An.envMap.value=me,An.flipEnvMap.value=me.isCubeTexture&&me.isRenderTargetTexture===!1?-1:1),Y.isMeshStandardMaterial&&Y.envMap===null&&O.environment!==null&&(An.envMapIntensity.value=O.environmentIntensity),gn&&(gt.setValue(I,"toneMappingExposure",x.toneMappingExposure),Ae.needsLights&&Ky(An,ma),ie&&Y.fog===!0&&H.refreshFogUniforms(An,ie),H.refreshMaterialUniforms(An,Y,Z,$,p.state.transmissionRenderTarget[M.id]),Uo.upload(I,Dp(Ae),An,Oe)),Y.isShaderMaterial&&Y.uniformsNeedUpdate===!0&&(Uo.upload(I,Dp(Ae),An,Oe),Y.uniformsNeedUpdate=!1),Y.isSpriteMaterial&&gt.setValue(I,"center",F.center),gt.setValue(I,"modelViewMatrix",F.modelViewMatrix),gt.setValue(I,"normalMatrix",F.normalMatrix),gt.setValue(I,"modelMatrix",F.matrixWorld),Y.isShaderMaterial||Y.isRawShaderMaterial){const en=Y.uniformsGroups;for(let on=0,bu=en.length;on<bu;on++){const Er=en[on];Le.update(Er,mn),Le.bind(Er,mn)}}return mn}function Ky(M,O){M.ambientLightColor.needsUpdate=O,M.lightProbe.needsUpdate=O,M.directionalLights.needsUpdate=O,M.directionalLightShadows.needsUpdate=O,M.pointLights.needsUpdate=O,M.pointLightShadows.needsUpdate=O,M.spotLights.needsUpdate=O,M.spotLightShadows.needsUpdate=O,M.rectAreaLights.needsUpdate=O,M.hemisphereLights.needsUpdate=O}function Qy(M){return M.isMeshLambertMaterial||M.isMeshToonMaterial||M.isMeshPhongMaterial||M.isMeshStandardMaterial||M.isShadowMaterial||M.isShaderMaterial&&M.lights===!0}this.getActiveCubeFace=function(){return A},this.getActiveMipmapLevel=function(){return R},this.getRenderTarget=function(){return L},this.setRenderTargetTextures=function(M,O,V){const Y=_e.get(M);Y.__autoAllocateDepthBuffer=M.resolveDepthBuffer===!1,Y.__autoAllocateDepthBuffer===!1&&(Y.__useRenderToTexture=!1),_e.get(M.texture).__webglTexture=O,_e.get(M.depthTexture).__webglTexture=Y.__autoAllocateDepthBuffer?void 0:V,Y.__hasExternalTextures=!0},this.setRenderTargetFramebuffer=function(M,O){const V=_e.get(M);V.__webglFramebuffer=O,V.__useDefaultFramebuffer=O===void 0};const $y=I.createFramebuffer();this.setRenderTarget=function(M,O=0,V=0){L=M,A=O,R=V;let Y=!0,F=null,ie=!1,he=!1;if(M){const me=_e.get(M);if(me.__useDefaultFramebuffer!==void 0)ve.bindFramebuffer(I.FRAMEBUFFER,null),Y=!1;else if(me.__webglFramebuffer===void 0)Oe.setupRenderTarget(M);else if(me.__hasExternalTextures)Oe.rebindTextures(M,_e.get(M.texture).__webglTexture,_e.get(M.depthTexture).__webglTexture);else if(M.depthBuffer){const Te=M.depthTexture;if(me.__boundDepthTexture!==Te){if(Te!==null&&_e.has(Te)&&(M.width!==Te.image.width||M.height!==Te.image.height))throw new Error("WebGLRenderTarget: Attached DepthTexture is initialized to the incorrect size.");Oe.setupDepthRenderbuffer(M)}}const Re=M.texture;(Re.isData3DTexture||Re.isDataArrayTexture||Re.isCompressedArrayTexture)&&(he=!0);const Ie=_e.get(M).__webglFramebuffer;M.isWebGLCubeRenderTarget?(Array.isArray(Ie[O])?F=Ie[O][V]:F=Ie[O],ie=!0):M.samples>0&&Oe.useMultisampledRTT(M)===!1?F=_e.get(M).__webglMultisampledFramebuffer:Array.isArray(Ie)?F=Ie[V]:F=Ie,P.copy(M.viewport),G.copy(M.scissor),U=M.scissorTest}else P.copy(ye).multiplyScalar(Z).floor(),G.copy(Ue).multiplyScalar(Z).floor(),U=nt;if(V!==0&&(F=$y),ve.bindFramebuffer(I.FRAMEBUFFER,F)&&Y&&ve.drawBuffers(M,F),ve.viewport(P),ve.scissor(G),ve.setScissorTest(U),ie){const me=_e.get(M.texture);I.framebufferTexture2D(I.FRAMEBUFFER,I.COLOR_ATTACHMENT0,I.TEXTURE_CUBE_MAP_POSITIVE_X+O,me.__webglTexture,V)}else if(he){const me=O;for(let Re=0;Re<M.textures.length;Re++){const Ie=_e.get(M.textures[Re]);I.framebufferTextureLayer(I.FRAMEBUFFER,I.COLOR_ATTACHMENT0+Re,Ie.__webglTexture,V,me)}}else if(M!==null&&V!==0){const me=_e.get(M.texture);I.framebufferTexture2D(I.FRAMEBUFFER,I.COLOR_ATTACHMENT0,I.TEXTURE_2D,me.__webglTexture,V)}E=-1},this.readRenderTargetPixels=function(M,O,V,Y,F,ie,he,xe=0){if(!(M&&M.isWebGLRenderTarget)){console.error("THREE.WebGLRenderer.readRenderTargetPixels: renderTarget is not THREE.WebGLRenderTarget.");return}let me=_e.get(M).__webglFramebuffer;if(M.isWebGLCubeRenderTarget&&he!==void 0&&(me=me[he]),me){ve.bindFramebuffer(I.FRAMEBUFFER,me);try{const Re=M.textures[xe],Ie=Re.format,Te=Re.type;if(!be.textureFormatReadable(Ie)){console.error("THREE.WebGLRenderer.readRenderTargetPixels: renderTarget is not in RGBA or implementation defined format.");return}if(!be.textureTypeReadable(Te)){console.error("THREE.WebGLRenderer.readRenderTargetPixels: renderTarget is not in UnsignedByteType or implementation defined type.");return}O>=0&&O<=M.width-Y&&V>=0&&V<=M.height-F&&(M.textures.length>1&&I.readBuffer(I.COLOR_ATTACHMENT0+xe),I.readPixels(O,V,Y,F,Ee.convert(Ie),Ee.convert(Te),ie))}finally{const Re=L!==null?_e.get(L).__webglFramebuffer:null;ve.bindFramebuffer(I.FRAMEBUFFER,Re)}}},this.readRenderTargetPixelsAsync=async function(M,O,V,Y,F,ie,he,xe=0){if(!(M&&M.isWebGLRenderTarget))throw new Error("THREE.WebGLRenderer.readRenderTargetPixels: renderTarget is not THREE.WebGLRenderTarget.");let me=_e.get(M).__webglFramebuffer;if(M.isWebGLCubeRenderTarget&&he!==void 0&&(me=me[he]),me)if(O>=0&&O<=M.width-Y&&V>=0&&V<=M.height-F){ve.bindFramebuffer(I.FRAMEBUFFER,me);const Re=M.textures[xe],Ie=Re.format,Te=Re.type;if(!be.textureFormatReadable(Ie))throw new Error("THREE.WebGLRenderer.readRenderTargetPixelsAsync: renderTarget is not in RGBA or implementation defined format.");if(!be.textureTypeReadable(Te))throw new Error("THREE.WebGLRenderer.readRenderTargetPixelsAsync: renderTarget is not in UnsignedByteType or implementation defined type.");const We=I.createBuffer();I.bindBuffer(I.PIXEL_PACK_BUFFER,We),I.bufferData(I.PIXEL_PACK_BUFFER,ie.byteLength,I.STREAM_READ),M.textures.length>1&&I.readBuffer(I.COLOR_ATTACHMENT0+xe),I.readPixels(O,V,Y,F,Ee.convert(Ie),Ee.convert(Te),0);const st=L!==null?_e.get(L).__webglFramebuffer:null;ve.bindFramebuffer(I.FRAMEBUFFER,st);const _t=I.fenceSync(I.SYNC_GPU_COMMANDS_COMPLETE,0);return I.flush(),await D_(I,_t,4),I.bindBuffer(I.PIXEL_PACK_BUFFER,We),I.getBufferSubData(I.PIXEL_PACK_BUFFER,0,ie),I.deleteBuffer(We),I.deleteSync(_t),ie}else throw new Error("THREE.WebGLRenderer.readRenderTargetPixelsAsync: requested read bounds are out of range.")},this.copyFramebufferToTexture=function(M,O=null,V=0){const Y=Math.pow(2,-V),F=Math.floor(M.image.width*Y),ie=Math.floor(M.image.height*Y),he=O!==null?O.x:0,xe=O!==null?O.y:0;Oe.setTexture2D(M,0),I.copyTexSubImage2D(I.TEXTURE_2D,V,0,0,he,xe,F,ie),ve.unbindTexture()};const eT=I.createFramebuffer(),tT=I.createFramebuffer();this.copyTextureToTexture=function(M,O,V=null,Y=null,F=0,ie=null){ie===null&&(F!==0?($s("WebGLRenderer: copyTextureToTexture function signature has changed to support src and dst mipmap levels."),ie=F,F=0):ie=0);let he,xe,me,Re,Ie,Te,We,st,_t;const ft=M.isCompressedTexture?M.mipmaps[ie]:M.image;if(V!==null)he=V.max.x-V.min.x,xe=V.max.y-V.min.y,me=V.isBox3?V.max.z-V.min.z:1,Re=V.min.x,Ie=V.min.y,Te=V.isBox3?V.min.z:0;else{const bn=Math.pow(2,-F);he=Math.floor(ft.width*bn),xe=Math.floor(ft.height*bn),M.isDataArrayTexture?me=ft.depth:M.isData3DTexture?me=Math.floor(ft.depth*bn):me=1,Re=0,Ie=0,Te=0}Y!==null?(We=Y.x,st=Y.y,_t=Y.z):(We=0,st=0,_t=0);const lt=Ee.convert(O.format),Ae=Ee.convert(O.type);let mt;O.isData3DTexture?(Oe.setTexture3D(O,0),mt=I.TEXTURE_3D):O.isDataArrayTexture||O.isCompressedArrayTexture?(Oe.setTexture2DArray(O,0),mt=I.TEXTURE_2D_ARRAY):(Oe.setTexture2D(O,0),mt=I.TEXTURE_2D),I.pixelStorei(I.UNPACK_FLIP_Y_WEBGL,O.flipY),I.pixelStorei(I.UNPACK_PREMULTIPLY_ALPHA_WEBGL,O.premultiplyAlpha),I.pixelStorei(I.UNPACK_ALIGNMENT,O.unpackAlignment);const Ke=I.getParameter(I.UNPACK_ROW_LENGTH),mn=I.getParameter(I.UNPACK_IMAGE_HEIGHT),xs=I.getParameter(I.UNPACK_SKIP_PIXELS),gn=I.getParameter(I.UNPACK_SKIP_ROWS),ma=I.getParameter(I.UNPACK_SKIP_IMAGES);I.pixelStorei(I.UNPACK_ROW_LENGTH,ft.width),I.pixelStorei(I.UNPACK_IMAGE_HEIGHT,ft.height),I.pixelStorei(I.UNPACK_SKIP_PIXELS,Re),I.pixelStorei(I.UNPACK_SKIP_ROWS,Ie),I.pixelStorei(I.UNPACK_SKIP_IMAGES,Te);const gt=M.isDataArrayTexture||M.isData3DTexture,An=O.isDataArrayTexture||O.isData3DTexture;if(M.isDepthTexture){const bn=_e.get(M),en=_e.get(O),on=_e.get(bn.__renderTarget),bu=_e.get(en.__renderTarget);ve.bindFramebuffer(I.READ_FRAMEBUFFER,on.__webglFramebuffer),ve.bindFramebuffer(I.DRAW_FRAMEBUFFER,bu.__webglFramebuffer);for(let Er=0;Er<me;Er++)gt&&(I.framebufferTextureLayer(I.READ_FRAMEBUFFER,I.COLOR_ATTACHMENT0,_e.get(M).__webglTexture,F,Te+Er),I.framebufferTextureLayer(I.DRAW_FRAMEBUFFER,I.COLOR_ATTACHMENT0,_e.get(O).__webglTexture,ie,_t+Er)),I.blitFramebuffer(Re,Ie,he,xe,We,st,he,xe,I.DEPTH_BUFFER_BIT,I.NEAREST);ve.bindFramebuffer(I.READ_FRAMEBUFFER,null),ve.bindFramebuffer(I.DRAW_FRAMEBUFFER,null)}else if(F!==0||M.isRenderTargetTexture||_e.has(M)){const bn=_e.get(M),en=_e.get(O);ve.bindFramebuffer(I.READ_FRAMEBUFFER,eT),ve.bindFramebuffer(I.DRAW_FRAMEBUFFER,tT);for(let on=0;on<me;on++)gt?I.framebufferTextureLayer(I.READ_FRAMEBUFFER,I.COLOR_ATTACHMENT0,bn.__webglTexture,F,Te+on):I.framebufferTexture2D(I.READ_FRAMEBUFFER,I.COLOR_ATTACHMENT0,I.TEXTURE_2D,bn.__webglTexture,F),An?I.framebufferTextureLayer(I.DRAW_FRAMEBUFFER,I.COLOR_ATTACHMENT0,en.__webglTexture,ie,_t+on):I.framebufferTexture2D(I.DRAW_FRAMEBUFFER,I.COLOR_ATTACHMENT0,I.TEXTURE_2D,en.__webglTexture,ie),F!==0?I.blitFramebuffer(Re,Ie,he,xe,We,st,he,xe,I.COLOR_BUFFER_BIT,I.NEAREST):An?I.copyTexSubImage3D(mt,ie,We,st,_t+on,Re,Ie,he,xe):I.copyTexSubImage2D(mt,ie,We,st,Re,Ie,he,xe);ve.bindFramebuffer(I.READ_FRAMEBUFFER,null),ve.bindFramebuffer(I.DRAW_FRAMEBUFFER,null)}else An?M.isDataTexture||M.isData3DTexture?I.texSubImage3D(mt,ie,We,st,_t,he,xe,me,lt,Ae,ft.data):O.isCompressedArrayTexture?I.compressedTexSubImage3D(mt,ie,We,st,_t,he,xe,me,lt,ft.data):I.texSubImage3D(mt,ie,We,st,_t,he,xe,me,lt,Ae,ft):M.isDataTexture?I.texSubImage2D(I.TEXTURE_2D,ie,We,st,he,xe,lt,Ae,ft.data):M.isCompressedTexture?I.compressedTexSubImage2D(I.TEXTURE_2D,ie,We,st,ft.width,ft.height,lt,ft.data):I.texSubImage2D(I.TEXTURE_2D,ie,We,st,he,xe,lt,Ae,ft);I.pixelStorei(I.UNPACK_ROW_LENGTH,Ke),I.pixelStorei(I.UNPACK_IMAGE_HEIGHT,mn),I.pixelStorei(I.UNPACK_SKIP_PIXELS,xs),I.pixelStorei(I.UNPACK_SKIP_ROWS,gn),I.pixelStorei(I.UNPACK_SKIP_IMAGES,ma),ie===0&&O.generateMipmaps&&I.generateMipmap(mt),ve.unbindTexture()},this.initRenderTarget=function(M){_e.get(M).__webglFramebuffer===void 0&&Oe.setupRenderTarget(M)},this.initTexture=function(M){M.isCubeTexture?Oe.setTextureCube(M,0):M.isData3DTexture?Oe.setTexture3D(M,0):M.isDataArrayTexture||M.isCompressedArrayTexture?Oe.setTexture2DArray(M,0):Oe.setTexture2D(M,0),ve.unbindTexture()},this.resetState=function(){A=0,R=0,L=null,ve.reset(),le.reset()},typeof __THREE_DEVTOOLS__<"u"&&__THREE_DEVTOOLS__.dispatchEvent(new CustomEvent("observe",{detail:this}))}get coordinateSystem(){return Jn}get outputColorSpace(){return this._outputColorSpace}set outputColorSpace(e){this._outputColorSpace=e;const t=this.getContext();t.drawingBufferColorSpace=Ze._getDrawingBufferColorSpace(e),t.unpackColorSpace=Ze._getUnpackColorSpace()}}function Mp(i,e){if(e===i_)return console.warn("THREE.BufferGeometryUtils.toTrianglesDrawMode(): Geometry already defined as triangles."),i;if(e===Ac||e===Bh){let t=i.getIndex();if(t===null){const a=[],o=i.getAttribute("position");if(o!==void 0){for(let c=0;c<o.count;c++)a.push(c);i.setIndex(a),t=i.getIndex()}else return console.error("THREE.BufferGeometryUtils.toTrianglesDrawMode(): Undefined position attribute. Processing not possible."),i}const n=t.count-2,r=[];if(e===Ac)for(let a=1;a<=n;a++)r.push(t.getX(0)),r.push(t.getX(a)),r.push(t.getX(a+1));else for(let a=0;a<n;a++)a%2===0?(r.push(t.getX(a)),r.push(t.getX(a+1)),r.push(t.getX(a+2))):(r.push(t.getX(a+2)),r.push(t.getX(a+1)),r.push(t.getX(a)));r.length/3!==n&&console.error("THREE.BufferGeometryUtils.toTrianglesDrawMode(): Unable to generate correct amount of triangles.");const s=i.clone();return s.setIndex(r),s.clearGroups(),s}else return console.error("THREE.BufferGeometryUtils.toTrianglesDrawMode(): Unknown draw mode:",e),i}class $E extends fs{constructor(e){super(e),this.dracoLoader=null,this.ktx2Loader=null,this.meshoptDecoder=null,this.pluginCallbacks=[],this.register(function(t){return new ry(t)}),this.register(function(t){return new sy(t)}),this.register(function(t){return new py(t)}),this.register(function(t){return new my(t)}),this.register(function(t){return new gy(t)}),this.register(function(t){return new oy(t)}),this.register(function(t){return new ly(t)}),this.register(function(t){return new cy(t)}),this.register(function(t){return new uy(t)}),this.register(function(t){return new iy(t)}),this.register(function(t){return new fy(t)}),this.register(function(t){return new ay(t)}),this.register(function(t){return new dy(t)}),this.register(function(t){return new hy(t)}),this.register(function(t){return new ty(t)}),this.register(function(t){return new vy(t)}),this.register(function(t){return new _y(t)})}load(e,t,n,r){const s=this;let a;if(this.resourcePath!=="")a=this.resourcePath;else if(this.path!==""){const l=fa.extractUrlBase(e);a=fa.resolveURL(l,this.path)}else a=fa.extractUrlBase(e);this.manager.itemStart(e);const o=function(l){r?r(l):console.error(l),s.manager.itemError(e),s.manager.itemEnd(e)},c=new kd(this.manager);c.setPath(this.path),c.setResponseType("arraybuffer"),c.setRequestHeader(this.requestHeader),c.setWithCredentials(this.withCredentials),c.load(e,function(l){try{s.parse(l,a,function(u){t(u),s.manager.itemEnd(e)},o)}catch(u){o(u)}},n,o)}setDRACOLoader(e){return this.dracoLoader=e,this}setKTX2Loader(e){return this.ktx2Loader=e,this}setMeshoptDecoder(e){return this.meshoptDecoder=e,this}register(e){return this.pluginCallbacks.indexOf(e)===-1&&this.pluginCallbacks.push(e),this}unregister(e){return this.pluginCallbacks.indexOf(e)!==-1&&this.pluginCallbacks.splice(this.pluginCallbacks.indexOf(e),1),this}parse(e,t,n,r){let s;const a={},o={},c=new TextDecoder;if(typeof e=="string")s=JSON.parse(e);else if(e instanceof ArrayBuffer)if(c.decode(new Uint8Array(e,0,4))===Sp){try{a[He.KHR_BINARY_GLTF]=new xy(e)}catch(f){r&&r(f);return}s=JSON.parse(a[He.KHR_BINARY_GLTF].content)}else s=JSON.parse(c.decode(e));else s=e;if(s.asset===void 0||s.asset.version[0]<2){r&&r(new Error("THREE.GLTFLoader: Unsupported asset. glTF versions >=2.0 are supported."));return}const l=new Dy(s,{path:t||this.resourcePath||"",crossOrigin:this.crossOrigin,requestHeader:this.requestHeader,manager:this.manager,ktx2Loader:this.ktx2Loader,meshoptDecoder:this.meshoptDecoder});l.fileLoader.setRequestHeader(this.requestHeader);for(let u=0;u<this.pluginCallbacks.length;u++){const f=this.pluginCallbacks[u](l);f.name||console.error("THREE.GLTFLoader: Invalid plugin found: missing name"),o[f.name]=f,a[f.name]=!0}if(s.extensionsUsed)for(let u=0;u<s.extensionsUsed.length;++u){const f=s.extensionsUsed[u],h=s.extensionsRequired||[];switch(f){case He.KHR_MATERIALS_UNLIT:a[f]=new ny;break;case He.KHR_DRACO_MESH_COMPRESSION:a[f]=new My(s,this.dracoLoader);break;case He.KHR_TEXTURE_TRANSFORM:a[f]=new Sy;break;case He.KHR_MESH_QUANTIZATION:a[f]=new Ey;break;default:h.indexOf(f)>=0&&o[f]===void 0&&console.warn('THREE.GLTFLoader: Unknown extension "'+f+'".')}}l.setExtensions(a),l.setPlugins(o),l.parse(n,r)}parseAsync(e,t){const n=this;return new Promise(function(r,s){n.parse(e,t,r,s)})}}function ey(){let i={};return{get:function(e){return i[e]},add:function(e,t){i[e]=t},remove:function(e){delete i[e]},removeAll:function(){i={}}}}const He={KHR_BINARY_GLTF:"KHR_binary_glTF",KHR_DRACO_MESH_COMPRESSION:"KHR_draco_mesh_compression",KHR_LIGHTS_PUNCTUAL:"KHR_lights_punctual",KHR_MATERIALS_CLEARCOAT:"KHR_materials_clearcoat",KHR_MATERIALS_DISPERSION:"KHR_materials_dispersion",KHR_MATERIALS_IOR:"KHR_materials_ior",KHR_MATERIALS_SHEEN:"KHR_materials_sheen",KHR_MATERIALS_SPECULAR:"KHR_materials_specular",KHR_MATERIALS_TRANSMISSION:"KHR_materials_transmission",KHR_MATERIALS_IRIDESCENCE:"KHR_materials_iridescence",KHR_MATERIALS_ANISOTROPY:"KHR_materials_anisotropy",KHR_MATERIALS_UNLIT:"KHR_materials_unlit",KHR_MATERIALS_VOLUME:"KHR_materials_volume",KHR_TEXTURE_BASISU:"KHR_texture_basisu",KHR_TEXTURE_TRANSFORM:"KHR_texture_transform",KHR_MESH_QUANTIZATION:"KHR_mesh_quantization",KHR_MATERIALS_EMISSIVE_STRENGTH:"KHR_materials_emissive_strength",EXT_MATERIALS_BUMP:"EXT_materials_bump",EXT_TEXTURE_WEBP:"EXT_texture_webp",EXT_TEXTURE_AVIF:"EXT_texture_avif",EXT_MESHOPT_COMPRESSION:"EXT_meshopt_compression",EXT_MESH_GPU_INSTANCING:"EXT_mesh_gpu_instancing"};class ty{constructor(e){this.parser=e,this.name=He.KHR_LIGHTS_PUNCTUAL,this.cache={refs:{},uses:{}}}_markDefs(){const e=this.parser,t=this.parser.json.nodes||[];for(let n=0,r=t.length;n<r;n++){const s=t[n];s.extensions&&s.extensions[this.name]&&s.extensions[this.name].light!==void 0&&e._addNodeRef(this.cache,s.extensions[this.name].light)}}_loadLight(e){const t=this.parser,n="light:"+e;let r=t.cache.get(n);if(r)return r;const s=t.json,c=((s.extensions&&s.extensions[this.name]||{}).lights||[])[e];let l;const u=new Pe(16777215);c.color!==void 0&&u.setRGB(c.color[0],c.color[1],c.color[2],Jt);const f=c.range!==void 0?c.range:0;switch(c.type){case"directional":l=new Vd(u),l.target.position.set(0,0,-1),l.add(l.target);break;case"point":l=new F0(u),l.distance=f;break;case"spot":l=new U0(u),l.distance=f,c.spot=c.spot||{},c.spot.innerConeAngle=c.spot.innerConeAngle!==void 0?c.spot.innerConeAngle:0,c.spot.outerConeAngle=c.spot.outerConeAngle!==void 0?c.spot.outerConeAngle:Math.PI/4,l.angle=c.spot.outerConeAngle,l.penumbra=1-c.spot.innerConeAngle/c.spot.outerConeAngle,l.target.position.set(0,0,-1),l.add(l.target);break;default:throw new Error("THREE.GLTFLoader: Unexpected light type: "+c.type)}return l.position.set(0,0,0),ni(l,c),c.intensity!==void 0&&(l.intensity=c.intensity),l.name=t.createUniqueName(c.name||"light_"+e),r=Promise.resolve(l),t.cache.add(n,r),r}getDependency(e,t){if(e==="light")return this._loadLight(t)}createNodeAttachment(e){const t=this,n=this.parser,s=n.json.nodes[e],o=(s.extensions&&s.extensions[this.name]||{}).light;return o===void 0?null:this._loadLight(o).then(function(c){return n._getNodeRef(t.cache,o,c)})}}class ny{constructor(){this.name=He.KHR_MATERIALS_UNLIT}getMaterialType(){return hr}extendParams(e,t,n){const r=[];e.color=new Pe(1,1,1),e.opacity=1;const s=t.pbrMetallicRoughness;if(s){if(Array.isArray(s.baseColorFactor)){const a=s.baseColorFactor;e.color.setRGB(a[0],a[1],a[2],Jt),e.opacity=a[3]}s.baseColorTexture!==void 0&&r.push(n.assignTexture(e,"map",s.baseColorTexture,Ft))}return Promise.all(r)}}class iy{constructor(e){this.parser=e,this.name=He.KHR_MATERIALS_EMISSIVE_STRENGTH}extendMaterialParams(e,t){const r=this.parser.json.materials[e];if(!r.extensions||!r.extensions[this.name])return Promise.resolve();const s=r.extensions[this.name].emissiveStrength;return s!==void 0&&(t.emissiveIntensity=s),Promise.resolve()}}class ry{constructor(e){this.parser=e,this.name=He.KHR_MATERIALS_CLEARCOAT}getMaterialType(e){const n=this.parser.json.materials[e];return!n.extensions||!n.extensions[this.name]?null:ei}extendMaterialParams(e,t){const n=this.parser,r=n.json.materials[e];if(!r.extensions||!r.extensions[this.name])return Promise.resolve();const s=[],a=r.extensions[this.name];if(a.clearcoatFactor!==void 0&&(t.clearcoat=a.clearcoatFactor),a.clearcoatTexture!==void 0&&s.push(n.assignTexture(t,"clearcoatMap",a.clearcoatTexture)),a.clearcoatRoughnessFactor!==void 0&&(t.clearcoatRoughness=a.clearcoatRoughnessFactor),a.clearcoatRoughnessTexture!==void 0&&s.push(n.assignTexture(t,"clearcoatRoughnessMap",a.clearcoatRoughnessTexture)),a.clearcoatNormalTexture!==void 0&&(s.push(n.assignTexture(t,"clearcoatNormalMap",a.clearcoatNormalTexture)),a.clearcoatNormalTexture.scale!==void 0)){const o=a.clearcoatNormalTexture.scale;t.clearcoatNormalScale=new Xe(o,o)}return Promise.all(s)}}class sy{constructor(e){this.parser=e,this.name=He.KHR_MATERIALS_DISPERSION}getMaterialType(e){const n=this.parser.json.materials[e];return!n.extensions||!n.extensions[this.name]?null:ei}extendMaterialParams(e,t){const r=this.parser.json.materials[e];if(!r.extensions||!r.extensions[this.name])return Promise.resolve();const s=r.extensions[this.name];return t.dispersion=s.dispersion!==void 0?s.dispersion:0,Promise.resolve()}}class ay{constructor(e){this.parser=e,this.name=He.KHR_MATERIALS_IRIDESCENCE}getMaterialType(e){const n=this.parser.json.materials[e];return!n.extensions||!n.extensions[this.name]?null:ei}extendMaterialParams(e,t){const n=this.parser,r=n.json.materials[e];if(!r.extensions||!r.extensions[this.name])return Promise.resolve();const s=[],a=r.extensions[this.name];return a.iridescenceFactor!==void 0&&(t.iridescence=a.iridescenceFactor),a.iridescenceTexture!==void 0&&s.push(n.assignTexture(t,"iridescenceMap",a.iridescenceTexture)),a.iridescenceIor!==void 0&&(t.iridescenceIOR=a.iridescenceIor),t.iridescenceThicknessRange===void 0&&(t.iridescenceThicknessRange=[100,400]),a.iridescenceThicknessMinimum!==void 0&&(t.iridescenceThicknessRange[0]=a.iridescenceThicknessMinimum),a.iridescenceThicknessMaximum!==void 0&&(t.iridescenceThicknessRange[1]=a.iridescenceThicknessMaximum),a.iridescenceThicknessTexture!==void 0&&s.push(n.assignTexture(t,"iridescenceThicknessMap",a.iridescenceThicknessTexture)),Promise.all(s)}}class oy{constructor(e){this.parser=e,this.name=He.KHR_MATERIALS_SHEEN}getMaterialType(e){const n=this.parser.json.materials[e];return!n.extensions||!n.extensions[this.name]?null:ei}extendMaterialParams(e,t){const n=this.parser,r=n.json.materials[e];if(!r.extensions||!r.extensions[this.name])return Promise.resolve();const s=[];t.sheenColor=new Pe(0,0,0),t.sheenRoughness=0,t.sheen=1;const a=r.extensions[this.name];if(a.sheenColorFactor!==void 0){const o=a.sheenColorFactor;t.sheenColor.setRGB(o[0],o[1],o[2],Jt)}return a.sheenRoughnessFactor!==void 0&&(t.sheenRoughness=a.sheenRoughnessFactor),a.sheenColorTexture!==void 0&&s.push(n.assignTexture(t,"sheenColorMap",a.sheenColorTexture,Ft)),a.sheenRoughnessTexture!==void 0&&s.push(n.assignTexture(t,"sheenRoughnessMap",a.sheenRoughnessTexture)),Promise.all(s)}}class ly{constructor(e){this.parser=e,this.name=He.KHR_MATERIALS_TRANSMISSION}getMaterialType(e){const n=this.parser.json.materials[e];return!n.extensions||!n.extensions[this.name]?null:ei}extendMaterialParams(e,t){const n=this.parser,r=n.json.materials[e];if(!r.extensions||!r.extensions[this.name])return Promise.resolve();const s=[],a=r.extensions[this.name];return a.transmissionFactor!==void 0&&(t.transmission=a.transmissionFactor),a.transmissionTexture!==void 0&&s.push(n.assignTexture(t,"transmissionMap",a.transmissionTexture)),Promise.all(s)}}class cy{constructor(e){this.parser=e,this.name=He.KHR_MATERIALS_VOLUME}getMaterialType(e){const n=this.parser.json.materials[e];return!n.extensions||!n.extensions[this.name]?null:ei}extendMaterialParams(e,t){const n=this.parser,r=n.json.materials[e];if(!r.extensions||!r.extensions[this.name])return Promise.resolve();const s=[],a=r.extensions[this.name];t.thickness=a.thicknessFactor!==void 0?a.thicknessFactor:0,a.thicknessTexture!==void 0&&s.push(n.assignTexture(t,"thicknessMap",a.thicknessTexture)),t.attenuationDistance=a.attenuationDistance||1/0;const o=a.attenuationColor||[1,1,1];return t.attenuationColor=new Pe().setRGB(o[0],o[1],o[2],Jt),Promise.all(s)}}class uy{constructor(e){this.parser=e,this.name=He.KHR_MATERIALS_IOR}getMaterialType(e){const n=this.parser.json.materials[e];return!n.extensions||!n.extensions[this.name]?null:ei}extendMaterialParams(e,t){const r=this.parser.json.materials[e];if(!r.extensions||!r.extensions[this.name])return Promise.resolve();const s=r.extensions[this.name];return t.ior=s.ior!==void 0?s.ior:1.5,Promise.resolve()}}class fy{constructor(e){this.parser=e,this.name=He.KHR_MATERIALS_SPECULAR}getMaterialType(e){const n=this.parser.json.materials[e];return!n.extensions||!n.extensions[this.name]?null:ei}extendMaterialParams(e,t){const n=this.parser,r=n.json.materials[e];if(!r.extensions||!r.extensions[this.name])return Promise.resolve();const s=[],a=r.extensions[this.name];t.specularIntensity=a.specularFactor!==void 0?a.specularFactor:1,a.specularTexture!==void 0&&s.push(n.assignTexture(t,"specularIntensityMap",a.specularTexture));const o=a.specularColorFactor||[1,1,1];return t.specularColor=new Pe().setRGB(o[0],o[1],o[2],Jt),a.specularColorTexture!==void 0&&s.push(n.assignTexture(t,"specularColorMap",a.specularColorTexture,Ft)),Promise.all(s)}}class hy{constructor(e){this.parser=e,this.name=He.EXT_MATERIALS_BUMP}getMaterialType(e){const n=this.parser.json.materials[e];return!n.extensions||!n.extensions[this.name]?null:ei}extendMaterialParams(e,t){const n=this.parser,r=n.json.materials[e];if(!r.extensions||!r.extensions[this.name])return Promise.resolve();const s=[],a=r.extensions[this.name];return t.bumpScale=a.bumpFactor!==void 0?a.bumpFactor:1,a.bumpTexture!==void 0&&s.push(n.assignTexture(t,"bumpMap",a.bumpTexture)),Promise.all(s)}}class dy{constructor(e){this.parser=e,this.name=He.KHR_MATERIALS_ANISOTROPY}getMaterialType(e){const n=this.parser.json.materials[e];return!n.extensions||!n.extensions[this.name]?null:ei}extendMaterialParams(e,t){const n=this.parser,r=n.json.materials[e];if(!r.extensions||!r.extensions[this.name])return Promise.resolve();const s=[],a=r.extensions[this.name];return a.anisotropyStrength!==void 0&&(t.anisotropy=a.anisotropyStrength),a.anisotropyRotation!==void 0&&(t.anisotropyRotation=a.anisotropyRotation),a.anisotropyTexture!==void 0&&s.push(n.assignTexture(t,"anisotropyMap",a.anisotropyTexture)),Promise.all(s)}}class py{constructor(e){this.parser=e,this.name=He.KHR_TEXTURE_BASISU}loadTexture(e){const t=this.parser,n=t.json,r=n.textures[e];if(!r.extensions||!r.extensions[this.name])return null;const s=r.extensions[this.name],a=t.options.ktx2Loader;if(!a){if(n.extensionsRequired&&n.extensionsRequired.indexOf(this.name)>=0)throw new Error("THREE.GLTFLoader: setKTX2Loader must be called before loading KTX2 textures");return null}return t.loadTextureImage(e,s.source,a)}}class my{constructor(e){this.parser=e,this.name=He.EXT_TEXTURE_WEBP}loadTexture(e){const t=this.name,n=this.parser,r=n.json,s=r.textures[e];if(!s.extensions||!s.extensions[t])return null;const a=s.extensions[t],o=r.images[a.source];let c=n.textureLoader;if(o.uri){const l=n.options.manager.getHandler(o.uri);l!==null&&(c=l)}return n.loadTextureImage(e,a.source,c)}}class gy{constructor(e){this.parser=e,this.name=He.EXT_TEXTURE_AVIF}loadTexture(e){const t=this.name,n=this.parser,r=n.json,s=r.textures[e];if(!s.extensions||!s.extensions[t])return null;const a=s.extensions[t],o=r.images[a.source];let c=n.textureLoader;if(o.uri){const l=n.options.manager.getHandler(o.uri);l!==null&&(c=l)}return n.loadTextureImage(e,a.source,c)}}class vy{constructor(e){this.name=He.EXT_MESHOPT_COMPRESSION,this.parser=e}loadBufferView(e){const t=this.parser.json,n=t.bufferViews[e];if(n.extensions&&n.extensions[this.name]){const r=n.extensions[this.name],s=this.parser.getDependency("buffer",r.buffer),a=this.parser.options.meshoptDecoder;if(!a||!a.supported){if(t.extensionsRequired&&t.extensionsRequired.indexOf(this.name)>=0)throw new Error("THREE.GLTFLoader: setMeshoptDecoder must be called before loading compressed files");return null}return s.then(function(o){const c=r.byteOffset||0,l=r.byteLength||0,u=r.count,f=r.byteStride,h=new Uint8Array(o,c,l);return a.decodeGltfBufferAsync?a.decodeGltfBufferAsync(u,f,h,r.mode,r.filter).then(function(d){return d.buffer}):a.ready.then(function(){const d=new ArrayBuffer(u*f);return a.decodeGltfBuffer(new Uint8Array(d),u,f,h,r.mode,r.filter),d})})}else return null}}class _y{constructor(e){this.name=He.EXT_MESH_GPU_INSTANCING,this.parser=e}createNodeMesh(e){const t=this.parser.json,n=t.nodes[e];if(!n.extensions||!n.extensions[this.name]||n.mesh===void 0)return null;const r=t.meshes[n.mesh];for(const l of r.primitives)if(l.mode!==Tn.TRIANGLES&&l.mode!==Tn.TRIANGLE_STRIP&&l.mode!==Tn.TRIANGLE_FAN&&l.mode!==void 0)return null;const a=n.extensions[this.name].attributes,o=[],c={};for(const l in a)o.push(this.parser.getDependency("accessor",a[l]).then(u=>(c[l]=u,c[l])));return o.length<1?null:(o.push(this.parser.createNodeMesh(e)),Promise.all(o).then(l=>{const u=l.pop(),f=u.isGroup?u.children:[u],h=l[0].count,d=[];for(const g of f){const v=new Be,m=new N,p=new Bi,T=new N(1,1,1),S=new c0(g.geometry,g.material,h);for(let x=0;x<h;x++)c.TRANSLATION&&m.fromBufferAttribute(c.TRANSLATION,x),c.ROTATION&&p.fromBufferAttribute(c.ROTATION,x),c.SCALE&&T.fromBufferAttribute(c.SCALE,x),S.setMatrixAt(x,v.compose(m,p,T));for(const x in c)if(x==="_COLOR_0"){const w=c[x];S.instanceColor=new eu(w.array,w.itemSize,w.normalized)}else x!=="TRANSLATION"&&x!=="ROTATION"&&x!=="SCALE"&&g.geometry.setAttribute(x,c[x]);ht.prototype.copy.call(S,g),this.parser.assignFinalMaterial(S),d.push(S)}return u.isGroup?(u.clear(),u.add(...d),u):d[0]}))}}const Sp="glTF",da=12,Ep={JSON:1313821514,BIN:5130562};class xy{constructor(e){this.name=He.KHR_BINARY_GLTF,this.content=null,this.body=null;const t=new DataView(e,0,da),n=new TextDecoder;if(this.header={magic:n.decode(new Uint8Array(e.slice(0,4))),version:t.getUint32(4,!0),length:t.getUint32(8,!0)},this.header.magic!==Sp)throw new Error("THREE.GLTFLoader: Unsupported glTF-Binary header.");if(this.header.version<2)throw new Error("THREE.GLTFLoader: Legacy binary file detected.");const r=this.header.length-da,s=new DataView(e,da);let a=0;for(;a<r;){const o=s.getUint32(a,!0);a+=4;const c=s.getUint32(a,!0);if(a+=4,c===Ep.JSON){const l=new Uint8Array(e,da+a,o);this.content=n.decode(l)}else if(c===Ep.BIN){const l=da+a;this.body=e.slice(l,l+o)}a+=o}if(this.content===null)throw new Error("THREE.GLTFLoader: JSON content not found.")}}class My{constructor(e,t){if(!t)throw new Error("THREE.GLTFLoader: No DRACOLoader instance provided.");this.name=He.KHR_DRACO_MESH_COMPRESSION,this.json=e,this.dracoLoader=t,this.dracoLoader.preload()}decodePrimitive(e,t){const n=this.json,r=this.dracoLoader,s=e.extensions[this.name].bufferView,a=e.extensions[this.name].attributes,o={},c={},l={};for(const u in a){const f=Su[u]||u.toLowerCase();o[f]=a[u]}for(const u in e.attributes){const f=Su[u]||u.toLowerCase();if(a[u]!==void 0){const h=n.accessors[e.attributes[u]],d=gs[h.componentType];l[f]=d.name,c[f]=h.normalized===!0}}return t.getDependency("bufferView",s).then(function(u){return new Promise(function(f,h){r.decodeDracoFile(u,function(d){for(const g in d.attributes){const v=d.attributes[g],m=c[g];m!==void 0&&(v.normalized=m)}f(d)},o,l,Jt,h)})})}}class Sy{constructor(){this.name=He.KHR_TEXTURE_TRANSFORM}extendTexture(e,t){return(t.texCoord===void 0||t.texCoord===e.channel)&&t.offset===void 0&&t.rotation===void 0&&t.scale===void 0||(e=e.clone(),t.texCoord!==void 0&&(e.channel=t.texCoord),t.offset!==void 0&&e.offset.fromArray(t.offset),t.rotation!==void 0&&(e.rotation=t.rotation),t.scale!==void 0&&e.repeat.fromArray(t.scale),e.needsUpdate=!0),e}}class Ey{constructor(){this.name=He.KHR_MESH_QUANTIZATION}}class yp extends ca{constructor(e,t,n,r){super(e,t,n,r)}copySampleValue_(e){const t=this.resultBuffer,n=this.sampleValues,r=this.valueSize,s=e*r*3+r;for(let a=0;a!==r;a++)t[a]=n[s+a];return t}interpolate_(e,t,n,r){const s=this.resultBuffer,a=this.sampleValues,o=this.valueSize,c=o*2,l=o*3,u=r-t,f=(n-t)/u,h=f*f,d=h*f,g=e*l,v=g-l,m=-2*d+3*h,p=d-h,T=1-m,S=p-h+f;for(let x=0;x!==o;x++){const w=a[v+x+o],A=a[v+x+c]*u,R=a[g+x+o],L=a[g+x]*u;s[x]=T*w+S*A+m*R+p*L}return s}}const yy=new Bi;class Ty extends yp{interpolate_(e,t,n,r){const s=super.interpolate_(e,t,n,r);return yy.fromArray(s).normalize().toArray(s),s}}const Tn={POINTS:0,LINES:1,LINE_LOOP:2,LINE_STRIP:3,TRIANGLES:4,TRIANGLE_STRIP:5,TRIANGLE_FAN:6},gs={5120:Int8Array,5121:Uint8Array,5122:Int16Array,5123:Uint16Array,5125:Uint32Array,5126:Float32Array},Tp={9728:qt,9729:hn,9984:wh,9985:Za,9986:Gs,9987:pi},Ap={33071:Oi,33648:ja,10497:Hr},Mu={SCALAR:1,VEC2:2,VEC3:3,VEC4:4,MAT2:4,MAT3:9,MAT4:16},Su={POSITION:"position",NORMAL:"normal",TANGENT:"tangent",TEXCOORD_0:"uv",TEXCOORD_1:"uv1",TEXCOORD_2:"uv2",TEXCOORD_3:"uv3",COLOR_0:"color",WEIGHTS_0:"skinWeight",JOINTS_0:"skinIndex"},Yi={scale:"scale",translation:"position",rotation:"quaternion",weights:"morphTargetInfluences"},Ay={CUBICSPLINE:void 0,LINEAR:qs,STEP:Zs},Eu={OPAQUE:"OPAQUE",MASK:"MASK",BLEND:"BLEND"};function by(i){return i.DefaultMaterial===void 0&&(i.DefaultMaterial=new Ro({color:16777215,emissive:0,metalness:1,roughness:1,transparent:!1,depthTest:!0,side:di})),i.DefaultMaterial}function Mr(i,e,t){for(const n in t.extensions)i[n]===void 0&&(e.userData.gltfExtensions=e.userData.gltfExtensions||{},e.userData.gltfExtensions[n]=t.extensions[n])}function ni(i,e){e.extras!==void 0&&(typeof e.extras=="object"?Object.assign(i.userData,e.extras):console.warn("THREE.GLTFLoader: Ignoring primitive type .extras, "+e.extras))}function wy(i,e,t){let n=!1,r=!1,s=!1;for(let l=0,u=e.length;l<u;l++){const f=e[l];if(f.POSITION!==void 0&&(n=!0),f.NORMAL!==void 0&&(r=!0),f.COLOR_0!==void 0&&(s=!0),n&&r&&s)break}if(!n&&!r&&!s)return Promise.resolve(i);const a=[],o=[],c=[];for(let l=0,u=e.length;l<u;l++){const f=e[l];if(n){const h=f.POSITION!==void 0?t.getDependency("accessor",f.POSITION):i.attributes.position;a.push(h)}if(r){const h=f.NORMAL!==void 0?t.getDependency("accessor",f.NORMAL):i.attributes.normal;o.push(h)}if(s){const h=f.COLOR_0!==void 0?t.getDependency("accessor",f.COLOR_0):i.attributes.color;c.push(h)}}return Promise.all([Promise.all(a),Promise.all(o),Promise.all(c)]).then(function(l){const u=l[0],f=l[1],h=l[2];return n&&(i.morphAttributes.position=u),r&&(i.morphAttributes.normal=f),s&&(i.morphAttributes.color=h),i.morphTargetsRelative=!0,i})}function Ry(i,e){if(i.updateMorphTargets(),e.weights!==void 0)for(let t=0,n=e.weights.length;t<n;t++)i.morphTargetInfluences[t]=e.weights[t];if(e.extras&&Array.isArray(e.extras.targetNames)){const t=e.extras.targetNames;if(i.morphTargetInfluences.length===t.length){i.morphTargetDictionary={};for(let n=0,r=t.length;n<r;n++)i.morphTargetDictionary[t[n]]=n}else console.warn("THREE.GLTFLoader: Invalid extras.targetNames length. Ignoring names.")}}function Cy(i){let e;const t=i.extensions&&i.extensions[He.KHR_DRACO_MESH_COMPRESSION];if(t?e="draco:"+t.bufferView+":"+t.indices+":"+yu(t.attributes):e=i.indices+":"+yu(i.attributes)+":"+i.mode,i.targets!==void 0)for(let n=0,r=i.targets.length;n<r;n++)e+=":"+yu(i.targets[n]);return e}function yu(i){let e="";const t=Object.keys(i).sort();for(let n=0,r=t.length;n<r;n++)e+=t[n]+":"+i[t[n]]+";";return e}function Tu(i){switch(i){case Int8Array:return 1/127;case Uint8Array:return 1/255;case Int16Array:return 1/32767;case Uint16Array:return 1/65535;default:throw new Error("THREE.GLTFLoader: Unsupported normalized accessor component type.")}}function Iy(i){return i.search(/\.jpe?g($|\?)/i)>0||i.search(/^data\:image\/jpeg/)===0?"image/jpeg":i.search(/\.webp($|\?)/i)>0||i.search(/^data\:image\/webp/)===0?"image/webp":i.search(/\.ktx2($|\?)/i)>0||i.search(/^data\:image\/ktx2/)===0?"image/ktx2":"image/png"}const Py=new Be;class Dy{constructor(e={},t={}){this.json=e,this.extensions={},this.plugins={},this.options=t,this.cache=new ey,this.associations=new Map,this.primitiveCache={},this.nodeCache={},this.meshCache={refs:{},uses:{}},this.cameraCache={refs:{},uses:{}},this.lightCache={refs:{},uses:{}},this.sourceCache={},this.textureCache={},this.nodeNamesUsed={};let n=!1,r=-1,s=!1,a=-1;if(typeof navigator<"u"){const o=navigator.userAgent;n=/^((?!chrome|android).)*safari/i.test(o)===!0;const c=o.match(/Version\/(\d+)/);r=n&&c?parseInt(c[1],10):-1,s=o.indexOf("Firefox")>-1,a=s?o.match(/Firefox\/([0-9]+)\./)[1]:-1}typeof createImageBitmap>"u"||n&&r<17||s&&a<98?this.textureLoader=new D0(this.options.manager):this.textureLoader=new k0(this.options.manager),this.textureLoader.setCrossOrigin(this.options.crossOrigin),this.textureLoader.setRequestHeader(this.options.requestHeader),this.fileLoader=new kd(this.options.manager),this.fileLoader.setResponseType("arraybuffer"),this.options.crossOrigin==="use-credentials"&&this.fileLoader.setWithCredentials(!0)}setExtensions(e){this.extensions=e}setPlugins(e){this.plugins=e}parse(e,t){const n=this,r=this.json,s=this.extensions;this.cache.removeAll(),this.nodeCache={},this._invokeAll(function(a){return a._markDefs&&a._markDefs()}),Promise.all(this._invokeAll(function(a){return a.beforeRoot&&a.beforeRoot()})).then(function(){return Promise.all([n.getDependencies("scene"),n.getDependencies("animation"),n.getDependencies("camera")])}).then(function(a){const o={scene:a[0][r.scene||0],scenes:a[0],animations:a[1],cameras:a[2],asset:r.asset,parser:n,userData:{}};return Mr(s,o,r),ni(o,r),Promise.all(n._invokeAll(function(c){return c.afterRoot&&c.afterRoot(o)})).then(function(){for(const c of o.scenes)c.updateMatrixWorld();e(o)})}).catch(t)}_markDefs(){const e=this.json.nodes||[],t=this.json.skins||[],n=this.json.meshes||[];for(let r=0,s=t.length;r<s;r++){const a=t[r].joints;for(let o=0,c=a.length;o<c;o++)e[a[o]].isBone=!0}for(let r=0,s=e.length;r<s;r++){const a=e[r];a.mesh!==void 0&&(this._addNodeRef(this.meshCache,a.mesh),a.skin!==void 0&&(n[a.mesh].isSkinnedMesh=!0)),a.camera!==void 0&&this._addNodeRef(this.cameraCache,a.camera)}}_addNodeRef(e,t){t!==void 0&&(e.refs[t]===void 0&&(e.refs[t]=e.uses[t]=0),e.refs[t]++)}_getNodeRef(e,t,n){if(e.refs[t]<=1)return n;const r=n.clone(),s=(a,o)=>{const c=this.associations.get(a);c!=null&&this.associations.set(o,c);for(const[l,u]of a.children.entries())s(u,o.children[l])};return s(n,r),r.name+="_instance_"+e.uses[t]++,r}_invokeOne(e){const t=Object.values(this.plugins);t.push(this);for(let n=0;n<t.length;n++){const r=e(t[n]);if(r)return r}return null}_invokeAll(e){const t=Object.values(this.plugins);t.unshift(this);const n=[];for(let r=0;r<t.length;r++){const s=e(t[r]);s&&n.push(s)}return n}getDependency(e,t){const n=e+":"+t;let r=this.cache.get(n);if(!r){switch(e){case"scene":r=this.loadScene(t);break;case"node":r=this._invokeOne(function(s){return s.loadNode&&s.loadNode(t)});break;case"mesh":r=this._invokeOne(function(s){return s.loadMesh&&s.loadMesh(t)});break;case"accessor":r=this.loadAccessor(t);break;case"bufferView":r=this._invokeOne(function(s){return s.loadBufferView&&s.loadBufferView(t)});break;case"buffer":r=this.loadBuffer(t);break;case"material":r=this._invokeOne(function(s){return s.loadMaterial&&s.loadMaterial(t)});break;case"texture":r=this._invokeOne(function(s){return s.loadTexture&&s.loadTexture(t)});break;case"skin":r=this.loadSkin(t);break;case"animation":r=this._invokeOne(function(s){return s.loadAnimation&&s.loadAnimation(t)});break;case"camera":r=this.loadCamera(t);break;default:if(r=this._invokeOne(function(s){return s!=this&&s.getDependency&&s.getDependency(e,t)}),!r)throw new Error("Unknown type: "+e);break}this.cache.add(n,r)}return r}getDependencies(e){let t=this.cache.get(e);if(!t){const n=this,r=this.json[e+(e==="mesh"?"es":"s")]||[];t=Promise.all(r.map(function(s,a){return n.getDependency(e,a)})),this.cache.add(e,t)}return t}loadBuffer(e){const t=this.json.buffers[e],n=this.fileLoader;if(t.type&&t.type!=="arraybuffer")throw new Error("THREE.GLTFLoader: "+t.type+" buffer type is not supported.");if(t.uri===void 0&&e===0)return Promise.resolve(this.extensions[He.KHR_BINARY_GLTF].body);const r=this.options;return new Promise(function(s,a){n.load(fa.resolveURL(t.uri,r.path),s,void 0,function(){a(new Error('THREE.GLTFLoader: Failed to load buffer "'+t.uri+'".'))})})}loadBufferView(e){const t=this.json.bufferViews[e];return this.getDependency("buffer",t.buffer).then(function(n){const r=t.byteLength||0,s=t.byteOffset||0;return n.slice(s,s+r)})}loadAccessor(e){const t=this,n=this.json,r=this.json.accessors[e];if(r.bufferView===void 0&&r.sparse===void 0){const a=Mu[r.type],o=gs[r.componentType],c=r.normalized===!0,l=new o(r.count*a);return Promise.resolve(new Kt(l,a,c))}const s=[];return r.bufferView!==void 0?s.push(this.getDependency("bufferView",r.bufferView)):s.push(null),r.sparse!==void 0&&(s.push(this.getDependency("bufferView",r.sparse.indices.bufferView)),s.push(this.getDependency("bufferView",r.sparse.values.bufferView))),Promise.all(s).then(function(a){const o=a[0],c=Mu[r.type],l=gs[r.componentType],u=l.BYTES_PER_ELEMENT,f=u*c,h=r.byteOffset||0,d=r.bufferView!==void 0?n.bufferViews[r.bufferView].byteStride:void 0,g=r.normalized===!0;let v,m;if(d&&d!==f){const p=Math.floor(h/d),T="InterleavedBuffer:"+r.bufferView+":"+r.componentType+":"+p+":"+r.count;let S=t.cache.get(T);S||(v=new l(o,p*d,r.count*d/u),S=new r0(v,d/u),t.cache.add(T,S)),m=new Jc(S,c,h%d/u,g)}else o===null?v=new l(r.count*c):v=new l(o,h,r.count*c),m=new Kt(v,c,g);if(r.sparse!==void 0){const p=Mu.SCALAR,T=gs[r.sparse.indices.componentType],S=r.sparse.indices.byteOffset||0,x=r.sparse.values.byteOffset||0,w=new T(a[1],S,r.sparse.count*p),A=new l(a[2],x,r.sparse.count*c);o!==null&&(m=new Kt(m.array.slice(),m.itemSize,m.normalized)),m.normalized=!1;for(let R=0,L=w.length;R<L;R++){const E=w[R];if(m.setX(E,A[R*c]),c>=2&&m.setY(E,A[R*c+1]),c>=3&&m.setZ(E,A[R*c+2]),c>=4&&m.setW(E,A[R*c+3]),c>=5)throw new Error("THREE.GLTFLoader: Unsupported itemSize in sparse BufferAttribute.")}m.normalized=g}return m})}loadTexture(e){const t=this.json,n=this.options,s=t.textures[e].source,a=t.images[s];let o=this.textureLoader;if(a.uri){const c=n.manager.getHandler(a.uri);c!==null&&(o=c)}return this.loadTextureImage(e,s,o)}loadTextureImage(e,t,n){const r=this,s=this.json,a=s.textures[e],o=s.images[t],c=(o.uri||o.bufferView)+":"+a.sampler;if(this.textureCache[c])return this.textureCache[c];const l=this.loadImageSource(t,n).then(function(u){u.flipY=!1,u.name=a.name||o.name||"",u.name===""&&typeof o.uri=="string"&&o.uri.startsWith("data:image/")===!1&&(u.name=o.uri);const h=(s.samplers||{})[a.sampler]||{};return u.magFilter=Tp[h.magFilter]||hn,u.minFilter=Tp[h.minFilter]||pi,u.wrapS=Ap[h.wrapS]||Hr,u.wrapT=Ap[h.wrapT]||Hr,u.generateMipmaps=!u.isCompressedTexture&&u.minFilter!==qt&&u.minFilter!==hn,r.associations.set(u,{textures:e}),u}).catch(function(){return null});return this.textureCache[c]=l,l}loadImageSource(e,t){const n=this,r=this.json,s=this.options;if(this.sourceCache[e]!==void 0)return this.sourceCache[e].then(f=>f.clone());const a=r.images[e],o=self.URL||self.webkitURL;let c=a.uri||"",l=!1;if(a.bufferView!==void 0)c=n.getDependency("bufferView",a.bufferView).then(function(f){l=!0;const h=new Blob([f],{type:a.mimeType});return c=o.createObjectURL(h),c});else if(a.uri===void 0)throw new Error("THREE.GLTFLoader: Image "+e+" is missing URI and bufferView");const u=Promise.resolve(c).then(function(f){return new Promise(function(h,d){let g=h;t.isImageBitmapLoader===!0&&(g=function(v){const m=new It(v);m.needsUpdate=!0,h(m)}),t.load(fa.resolveURL(f,s.path),g,void 0,d)})}).then(function(f){return l===!0&&o.revokeObjectURL(c),ni(f,a),f.userData.mimeType=a.mimeType||Iy(a.uri),f}).catch(function(f){throw console.error("THREE.GLTFLoader: Couldn't load texture",c),f});return this.sourceCache[e]=u,u}assignTexture(e,t,n,r){const s=this;return this.getDependency("texture",n.index).then(function(a){if(!a)return null;if(n.texCoord!==void 0&&n.texCoord>0&&(a=a.clone(),a.channel=n.texCoord),s.extensions[He.KHR_TEXTURE_TRANSFORM]){const o=n.extensions!==void 0?n.extensions[He.KHR_TEXTURE_TRANSFORM]:void 0;if(o){const c=s.associations.get(a);a=s.extensions[He.KHR_TEXTURE_TRANSFORM].extendTexture(a,o),s.associations.set(a,c)}}return r!==void 0&&(a.colorSpace=r),e[t]=a,a})}assignFinalMaterial(e){const t=e.geometry;let n=e.material;const r=t.attributes.tangent===void 0,s=t.attributes.color!==void 0,a=t.attributes.normal===void 0;if(e.isPoints){const o="PointsMaterial:"+n.uuid;let c=this.cache.get(o);c||(c=new Pd,kn.prototype.copy.call(c,n),c.color.copy(n.color),c.map=n.map,c.sizeAttenuation=!1,this.cache.add(o,c)),n=c}else if(e.isLine){const o="LineBasicMaterial:"+n.uuid;let c=this.cache.get(o);c||(c=new bd,kn.prototype.copy.call(c,n),c.color.copy(n.color),c.map=n.map,this.cache.add(o,c)),n=c}if(r||s||a){let o="ClonedMaterial:"+n.uuid+":";r&&(o+="derivative-tangents:"),s&&(o+="vertex-colors:"),a&&(o+="flat-shading:");let c=this.cache.get(o);c||(c=n.clone(),s&&(c.vertexColors=!0),a&&(c.flatShading=!0),r&&(c.normalScale&&(c.normalScale.y*=-1),c.clearcoatNormalScale&&(c.clearcoatNormalScale.y*=-1)),this.cache.add(o,c),this.associations.set(c,this.associations.get(n))),n=c}e.material=n}getMaterialType(){return Ro}loadMaterial(e){const t=this,n=this.json,r=this.extensions,s=n.materials[e];let a;const o={},c=s.extensions||{},l=[];if(c[He.KHR_MATERIALS_UNLIT]){const f=r[He.KHR_MATERIALS_UNLIT];a=f.getMaterialType(),l.push(f.extendParams(o,s,t))}else{const f=s.pbrMetallicRoughness||{};if(o.color=new Pe(1,1,1),o.opacity=1,Array.isArray(f.baseColorFactor)){const h=f.baseColorFactor;o.color.setRGB(h[0],h[1],h[2],Jt),o.opacity=h[3]}f.baseColorTexture!==void 0&&l.push(t.assignTexture(o,"map",f.baseColorTexture,Ft)),o.metalness=f.metallicFactor!==void 0?f.metallicFactor:1,o.roughness=f.roughnessFactor!==void 0?f.roughnessFactor:1,f.metallicRoughnessTexture!==void 0&&(l.push(t.assignTexture(o,"metalnessMap",f.metallicRoughnessTexture)),l.push(t.assignTexture(o,"roughnessMap",f.metallicRoughnessTexture))),a=this._invokeOne(function(h){return h.getMaterialType&&h.getMaterialType(e)}),l.push(Promise.all(this._invokeAll(function(h){return h.extendMaterialParams&&h.extendMaterialParams(e,o)})))}s.doubleSided===!0&&(o.side=Zn);const u=s.alphaMode||Eu.OPAQUE;if(u===Eu.BLEND?(o.transparent=!0,o.depthWrite=!1):(o.transparent=!1,u===Eu.MASK&&(o.alphaTest=s.alphaCutoff!==void 0?s.alphaCutoff:.5)),s.normalTexture!==void 0&&a!==hr&&(l.push(t.assignTexture(o,"normalMap",s.normalTexture)),o.normalScale=new Xe(1,1),s.normalTexture.scale!==void 0)){const f=s.normalTexture.scale;o.normalScale.set(f,f)}if(s.occlusionTexture!==void 0&&a!==hr&&(l.push(t.assignTexture(o,"aoMap",s.occlusionTexture)),s.occlusionTexture.strength!==void 0&&(o.aoMapIntensity=s.occlusionTexture.strength)),s.emissiveFactor!==void 0&&a!==hr){const f=s.emissiveFactor;o.emissive=new Pe().setRGB(f[0],f[1],f[2],Jt)}return s.emissiveTexture!==void 0&&a!==hr&&l.push(t.assignTexture(o,"emissiveMap",s.emissiveTexture,Ft)),Promise.all(l).then(function(){const f=new a(o);return s.name&&(f.name=s.name),ni(f,s),t.associations.set(f,{materials:e}),s.extensions&&Mr(r,f,s),f})}createUniqueName(e){const t=tt.sanitizeNodeName(e||"");return t in this.nodeNamesUsed?t+"_"+ ++this.nodeNamesUsed[t]:(this.nodeNamesUsed[t]=0,t)}loadGeometries(e){const t=this,n=this.extensions,r=this.primitiveCache;function s(o){return n[He.KHR_DRACO_MESH_COMPRESSION].decodePrimitive(o,t).then(function(c){return bp(c,o,t)})}const a=[];for(let o=0,c=e.length;o<c;o++){const l=e[o],u=Cy(l),f=r[u];if(f)a.push(f.promise);else{let h;l.extensions&&l.extensions[He.KHR_DRACO_MESH_COMPRESSION]?h=s(l):h=bp(new $n,l,t),r[u]={primitive:l,promise:h},a.push(h)}}return Promise.all(a)}loadMesh(e){const t=this,n=this.json,r=this.extensions,s=n.meshes[e],a=s.primitives,o=[];for(let c=0,l=a.length;c<l;c++){const u=a[c].material===void 0?by(this.cache):this.getDependency("material",a[c].material);o.push(u)}return o.push(t.loadGeometries(a)),Promise.all(o).then(function(c){const l=c.slice(0,c.length-1),u=c[c.length-1],f=[];for(let d=0,g=u.length;d<g;d++){const v=u[d],m=a[d];let p;const T=l[d];if(m.mode===Tn.TRIANGLES||m.mode===Tn.TRIANGLE_STRIP||m.mode===Tn.TRIANGLE_FAN||m.mode===void 0)p=s.isSkinnedMesh===!0?new a0(v,T):new sn(v,T),p.isSkinnedMesh===!0&&p.normalizeSkinWeights(),m.mode===Tn.TRIANGLE_STRIP?p.geometry=Mp(p.geometry,Bh):m.mode===Tn.TRIANGLE_FAN&&(p.geometry=Mp(p.geometry,Ac));else if(m.mode===Tn.LINES)p=new d0(v,T);else if(m.mode===Tn.LINE_STRIP)p=new ru(v,T);else if(m.mode===Tn.LINE_LOOP)p=new p0(v,T);else if(m.mode===Tn.POINTS)p=new m0(v,T);else throw new Error("THREE.GLTFLoader: Primitive mode unsupported: "+m.mode);Object.keys(p.geometry.morphAttributes).length>0&&Ry(p,s),p.name=t.createUniqueName(s.name||"mesh_"+e),ni(p,s),m.extensions&&Mr(r,p,m),t.assignFinalMaterial(p),f.push(p)}for(let d=0,g=f.length;d<g;d++)t.associations.set(f[d],{meshes:e,primitives:d});if(f.length===1)return s.extensions&&Mr(r,f[0],s),f[0];const h=new yi;s.extensions&&Mr(r,h,s),t.associations.set(h,{meshes:e});for(let d=0,g=f.length;d<g;d++)h.add(f[d]);return h})}loadCamera(e){let t;const n=this.json.cameras[e],r=n[n.type];if(!r){console.warn("THREE.GLTFLoader: Missing camera parameters.");return}return n.type==="perspective"?t=new an(I_.radToDeg(r.yfov),r.aspectRatio||1,r.znear||1,r.zfar||2e6):n.type==="orthographic"&&(t=new Po(-r.xmag,r.xmag,r.ymag,-r.ymag,r.znear,r.zfar)),n.name&&(t.name=this.createUniqueName(n.name)),ni(t,n),Promise.resolve(t)}loadSkin(e){const t=this.json.skins[e],n=[];for(let r=0,s=t.joints.length;r<s;r++)n.push(this._loadNodeShallow(t.joints[r]));return t.inverseBindMatrices!==void 0?n.push(this.getDependency("accessor",t.inverseBindMatrices)):n.push(null),Promise.all(n).then(function(r){const s=r.pop(),a=r,o=[],c=[];for(let l=0,u=a.length;l<u;l++){const f=a[l];if(f){o.push(f);const h=new Be;s!==null&&h.fromArray(s.array,l*16),c.push(h)}else console.warn('THREE.GLTFLoader: Joint "%s" could not be found.',t.joints[l])}return new $c(o,c)})}loadAnimation(e){const t=this.json,n=this,r=t.animations[e],s=r.name?r.name:"animation_"+e,a=[],o=[],c=[],l=[],u=[];for(let f=0,h=r.channels.length;f<h;f++){const d=r.channels[f],g=r.samplers[d.sampler],v=d.target,m=v.node,p=r.parameters!==void 0?r.parameters[g.input]:g.input,T=r.parameters!==void 0?r.parameters[g.output]:g.output;v.node!==void 0&&(a.push(this.getDependency("node",m)),o.push(this.getDependency("accessor",p)),c.push(this.getDependency("accessor",T)),l.push(g),u.push(v))}return Promise.all([Promise.all(a),Promise.all(o),Promise.all(c),Promise.all(l),Promise.all(u)]).then(function(f){const h=f[0],d=f[1],g=f[2],v=f[3],m=f[4],p=[];for(let S=0,x=h.length;S<x;S++){const w=h[S],A=d[S],R=g[S],L=v[S],E=m[S];if(w===void 0)continue;w.updateMatrix&&w.updateMatrix();const y=n._createAnimationTracks(w,A,R,L,E);if(y)for(let P=0;P<y.length;P++)p.push(y[P])}const T=new A0(s,void 0,p);return ni(T,r),T})}createNodeMesh(e){const t=this.json,n=this,r=t.nodes[e];return r.mesh===void 0?null:n.getDependency("mesh",r.mesh).then(function(s){const a=n._getNodeRef(n.meshCache,r.mesh,s);return r.weights!==void 0&&a.traverse(function(o){if(o.isMesh)for(let c=0,l=r.weights.length;c<l;c++)o.morphTargetInfluences[c]=r.weights[c]}),a})}loadNode(e){const t=this.json,n=this,r=t.nodes[e],s=n._loadNodeShallow(e),a=[],o=r.children||[];for(let l=0,u=o.length;l<u;l++)a.push(n.getDependency("node",o[l]));const c=r.skin===void 0?Promise.resolve(null):n.getDependency("skin",r.skin);return Promise.all([s,Promise.all(a),c]).then(function(l){const u=l[0],f=l[1],h=l[2];h!==null&&u.traverse(function(d){d.isSkinnedMesh&&d.bind(h,Py)});for(let d=0,g=f.length;d<g;d++)u.add(f[d]);return u})}_loadNodeShallow(e){const t=this.json,n=this.extensions,r=this;if(this.nodeCache[e]!==void 0)return this.nodeCache[e];const s=t.nodes[e],a=s.name?r.createUniqueName(s.name):"",o=[],c=r._invokeOne(function(l){return l.createNodeMesh&&l.createNodeMesh(e)});return c&&o.push(c),s.camera!==void 0&&o.push(r.getDependency("camera",s.camera).then(function(l){return r._getNodeRef(r.cameraCache,s.camera,l)})),r._invokeAll(function(l){return l.createNodeAttachment&&l.createNodeAttachment(e)}).forEach(function(l){o.push(l)}),this.nodeCache[e]=Promise.all(o).then(function(l){let u;if(s.isBone===!0?u=new Sd:l.length>1?u=new yi:l.length===1?u=l[0]:u=new ht,u!==l[0])for(let f=0,h=l.length;f<h;f++)u.add(l[f]);if(s.name&&(u.userData.name=s.name,u.name=a),ni(u,s),s.extensions&&Mr(n,u,s),s.matrix!==void 0){const f=new Be;f.fromArray(s.matrix),u.applyMatrix4(f)}else s.translation!==void 0&&u.position.fromArray(s.translation),s.rotation!==void 0&&u.quaternion.fromArray(s.rotation),s.scale!==void 0&&u.scale.fromArray(s.scale);if(!r.associations.has(u))r.associations.set(u,{});else if(s.mesh!==void 0&&r.meshCache.refs[s.mesh]>1){const f=r.associations.get(u);r.associations.set(u,{...f})}return r.associations.get(u).nodes=e,u}),this.nodeCache[e]}loadScene(e){const t=this.extensions,n=this.json.scenes[e],r=this,s=new yi;n.name&&(s.name=r.createUniqueName(n.name)),ni(s,n),n.extensions&&Mr(t,s,n);const a=n.nodes||[],o=[];for(let c=0,l=a.length;c<l;c++)o.push(r.getDependency("node",a[c]));return Promise.all(o).then(function(c){for(let u=0,f=c.length;u<f;u++)s.add(c[u]);const l=u=>{const f=new Map;for(const[h,d]of r.associations)(h instanceof kn||h instanceof It)&&f.set(h,d);return u.traverse(h=>{const d=r.associations.get(h);d!=null&&f.set(h,d)}),f};return r.associations=l(s),s})}_createAnimationTracks(e,t,n,r,s){const a=[],o=e.name?e.name:e.uuid,c=[];Yi[s.path]===Yi.weights?e.traverse(function(h){h.morphTargetInfluences&&c.push(h.name?h.name:h.uuid)}):c.push(o);let l;switch(Yi[s.path]){case Yi.weights:l=os;break;case Yi.rotation:l=ls;break;case Yi.translation:case Yi.scale:l=us;break;default:n.itemSize===1?l=os:l=us;break}const u=r.interpolation!==void 0?Ay[r.interpolation]:qs,f=this._getArrayFromAccessor(n);for(let h=0,d=c.length;h<d;h++){const g=new l(c[h]+"."+Yi[s.path],t.array,f,u);r.interpolation==="CUBICSPLINE"&&this._createCubicSplineTrackInterpolant(g),a.push(g)}return a}_getArrayFromAccessor(e){let t=e.array;if(e.normalized){const n=Tu(t.constructor),r=new Float32Array(t.length);for(let s=0,a=t.length;s<a;s++)r[s]=t[s]*n;t=r}return t}_createCubicSplineTrackInterpolant(e){e.createInterpolant=function(n){const r=this instanceof ls?Ty:yp;return new r(this.times,this.values,this.getValueSize()/3,n)},e.createInterpolant.isInterpolantFactoryMethodGLTFCubicSpline=!0}}function Ly(i,e,t){const n=e.attributes,r=new gi;if(n.POSITION!==void 0){const o=t.json.accessors[n.POSITION],c=o.min,l=o.max;if(c!==void 0&&l!==void 0){if(r.set(new N(c[0],c[1],c[2]),new N(l[0],l[1],l[2])),o.normalized){const u=Tu(gs[o.componentType]);r.min.multiplyScalar(u),r.max.multiplyScalar(u)}}else{console.warn("THREE.GLTFLoader: Missing min/max properties for accessor POSITION.");return}}else return;const s=e.targets;if(s!==void 0){const o=new N,c=new N;for(let l=0,u=s.length;l<u;l++){const f=s[l];if(f.POSITION!==void 0){const h=t.json.accessors[f.POSITION],d=h.min,g=h.max;if(d!==void 0&&g!==void 0){if(c.setX(Math.max(Math.abs(d[0]),Math.abs(g[0]))),c.setY(Math.max(Math.abs(d[1]),Math.abs(g[1]))),c.setZ(Math.max(Math.abs(d[2]),Math.abs(g[2]))),h.normalized){const v=Tu(gs[h.componentType]);c.multiplyScalar(v)}o.max(c)}else console.warn("THREE.GLTFLoader: Missing min/max properties for accessor POSITION.")}}r.expandByVector(o)}i.boundingBox=r;const a=new Kn;r.getCenter(a.center),a.radius=r.min.distanceTo(r.max)/2,i.boundingSphere=a}function bp(i,e,t){const n=e.attributes,r=[];function s(a,o){return t.getDependency("accessor",a).then(function(c){i.setAttribute(o,c)})}for(const a in n){const o=Su[a]||a.toLowerCase();o in i.attributes||r.push(s(n[a],o))}if(e.indices!==void 0&&!i.index){const a=t.getDependency("accessor",e.indices).then(function(o){i.setIndex(o)});r.push(a)}return Ze.workingColorSpace!==Jt&&"COLOR_0"in n&&console.warn(`THREE.GLTFLoader: Converting vertex colors from "srgb-linear" to "${Ze.workingColorSpace}" not supported.`),ni(i,e),Ly(i,e,t),Promise.all(r).then(function(){return e.targets!==void 0?wy(i,e.targets,t):i})}const wp={x:new N(1,0,0),y:new N(0,0,-1),z:new N(0,1,0)};let vs=null,Fo="models/";const Ny=new $E,pa=new Map;function Uy(i){i!==Fo&&(Fo=i.endsWith("/")?i:i+"/",vs=null,pa.clear())}function Oy(){if(vs)return vs;const i=fetch(Fo+"index.json").then(e=>e.json()).catch(()=>(vs===i&&(vs=null),{items:{},models:{}}));return vs=i,i}async function Fy(i){const e=await Oy(),t=e.items[i];if(!t||!e.models[t])return null;let n=pa.get(t);if(!n){const s=Ny.loadAsync(`${Fo}m${t}.glb`).then(a=>a.scene,()=>(pa.get(t)===s&&pa.delete(t),null));n=s,pa.set(t,n)}const r=await n;return r?{object:By(r.clone(!0)),shape:e.models[t]}:null}function By(i){return i.traverse(e=>{const t=e;if(!t.isMesh)return;const n=Array.isArray(t.material)?t.material[0]:t.material;t.material=new Ro({map:n.map,color:n.color,alphaTest:n.map&&n.transparent?.5:0,side:n.side,roughness:.75,metalness:0}),t.castShadow=!0}),i}Uy("http://mta/items/web/models/");class ky{renderer;scene=new i0;camera=new Po(0,1,0,-1,1,4e3);lamp=new Vd(16774370,2.4);cloth;thing=null;asked="";w=1;h=1;frames=0;constructor(e){this.renderer=new QE({canvas:e,alpha:!0,antialias:!0}),e.addEventListener("webglcontextlost",this.lost),e.addEventListener("webglcontextrestored",this.restored),this.renderer.setClearColor(0,0),this.renderer.shadowMap.enabled=!0,this.renderer.shadowMap.type=Mh,this.camera.position.z=2e3,this.lamp.castShadow=!0,this.lamp.shadow.radius=4,this.lamp.shadow.bias=-8e-4,this.lamp.shadow.mapSize.set(1024,1024),this.cloth=new sn(new la(1,1),new g0({opacity:.5})),this.cloth.receiveShadow=!0,this.scene.add(this.lamp,this.lamp.target,this.cloth,new L0(16777215,7829612,1.25))}resize(e,t){if(e<1||t<1||e===this.w&&t===this.h)return;this.w=e,this.h=t,this.renderer.setPixelRatio(Math.min(window.devicePixelRatio,2)),this.renderer.setSize(e,t,!1),Object.assign(this.camera,{left:0,right:e,top:0,bottom:-t}),this.camera.updateProjectionMatrix(),this.cloth.scale.set(e*2,t*2,1),this.cloth.position.set(e/2,-t/2,0);const n=Math.max(e,t);this.lamp.target.position.set(e/2,-t/2,0),this.lamp.position.set(e/2-n*.55,-t/2+n*.75,n*1.6),Object.assign(this.lamp.shadow.camera,{left:-n,right:n,top:n,bottom:-n,near:1,far:n*4}),this.lamp.shadow.camera.updateProjectionMatrix(),this.fit(),this.draw()}async show(e){this.asked=e;const t=await Fy(e);if(this.asked!==e||(this.thing&&this.scene.remove(this.thing),this.thing=null,!t))return!1;const{object:n,shape:r}=t,s=[...r.dims].sort((f,h)=>f-h),a=Math.max(s[2],1e-4);n.scale.setScalar(1/a);const o=new yi,c=wp[r.thin].clone(),l=wp[r.long].clone();o.quaternion.setFromRotationMatrix(new Be().makeBasis(l,new N().crossVectors(c,l),c)).invert(),o.add(n);const u=new yi;return u.rotation.z=.1,u.add(o),u.userData={across:s[1]/a,thick:s[0]/a},this.thing=u,this.scene.add(u),this.fit(),this.draw(),!0}fit(){const e=this.thing;if(!e)return;const{across:t,thick:n}=e.userData,r=Math.min(this.w*.78,this.h*.74/Math.max(t,.05));e.scale.setScalar(r),e.position.set(this.w/2,-this.h/2,0),e.children[0].position.z=n/2}draw(){this.thing&&(this.renderer.render(this.scene,this.camera),this.frames++)}lost=()=>{zs({t:"error",text:"webgl context lost (held)"})};restored=()=>{this.draw()};dispose(){this.renderer.domElement.removeEventListener("webglcontextlost",this.lost),this.renderer.domElement.removeEventListener("webglcontextrestored",this.restored),this.renderer.dispose()}}var zy=Ct('<div class="row svelte-mgilnm"><span> </span></div>'),_s=Ct('<div class="row svelte-mgilnm"><!></div>'),Hy=Ct('<b class="tick svelte-mgilnm"> </b>'),Gy=Ct('<div><p class="label svelte-mgilnm"><span class="svelte-mgilnm"> </span><!></p></div>'),Vy=Ct('<div class="row svelte-mgilnm"><p class="name svelte-mgilnm"> </p></div>'),Wy=Ct('<div class="srow"><!></div>'),Xy=Ct('<div class="row svelte-mgilnm"><p class="name gained svelte-mgilnm"> </p></div>'),Yy=Ct('<img class="site-mark svelte-mgilnm"/>'),jy=Ct('<div class="strip svelte-mgilnm"><div class="top svelte-mgilnm"><!> <!> <div><div class="held-in svelte-mgilnm"><div><canvas class="svelte-mgilnm"></canvas></div> <!></div></div> <div></div> <div></div> <div></div> <div><!> <!></div></div> <div class="foot svelte-mgilnm"><div class="skills svelte-mgilnm"></div> <!> <!> <!></div></div>');function Zy(i,e){ys(e,!0);const t=[-.8,.5,-.4,.7,-.6,.35,-.7,.45],n=C=>`transform: rotate(${t[C%t.length]}deg)`,r=[9.5,5.2],s=100;let a,o=wt(void 0),c=wt(void 0),l=wt(void 0),u=wt(void 0),f,h,d=null,g=wt(!1),v=wt(""),m=wt(10);const p=Ht(()=>e.view.held?.uname??"");function T(C,H){const B=new Map;return C.map(ee=>{const j=H(ee),ae=B.get(j)??0;return B.set(j,ae+1),{k:`${j}\0${ae}`,v:ee}})}const S=Ht(()=>T(e.view.meters,C=>C.id)),x=Ht(()=>T(e.view.stamps,C=>C.label+"\0"+C.tone)),w=Ht(()=>T(e.view.keys,C=>C.key+"\0"+C.text)),A=Ht(()=>T(e.view.voice.talking,C=>C)),R=Ht(()=>T(e.view.skills.slice(0,re(m)),C=>C.name));Is(()=>{const C=re(p);!C||!re(g)||!d||C===re(v)||d.show(C).then(H=>{re(p)===C&&(Nt(v,H?C:"",!0),H&&re(o)?.animate(...L()))})}),Is(()=>{const C=16*e.view.unit;d?.resize(Math.round(r[0]*C),Math.round(r[1]*C))});const L=()=>{const C=getComputedStyle(document.documentElement),H=window.matchMedia?.("(prefers-reduced-motion: reduce)").matches;return[[{transform:"rotate(1.6deg) scale(1.04)",opacity:.55,boxShadow:C.getPropertyValue("--shadow-held")},{transform:"rotate(1.1deg) scale(1)",opacity:1}],{duration:H?0:parseFloat(C.getPropertyValue("--motion-hud-in"))||260,easing:C.getPropertyValue("--ease-hud").trim()||"ease-out"}]};let E=0,y=0;const P=C=>{if(!C||!C.isConnected||!C.offsetParent)return;const H=C.getBoundingClientRect();return H.width&&H.height?[Math.round(H.left),Math.round(H.top),Math.round(H.width),Math.round(H.height)]:void 0};function G(){if(y)return;const C=Math.max(0,s-(performance.now()-E));y=window.setTimeout(()=>{y=0,E=performance.now();const H={},B=e.view.held?P(re(c)):void 0,ee=P(re(l)),j=P(re(u));B&&(H.held=B),ee&&(H.meters=ee),j&&(H.keys=j),e.onlayout(H)},C)}function U(){const C=h.firstElementChild,H=(C?C.offsetHeight:1.2*16*e.view.unit)+.25*16*e.view.unit;Nt(m,Math.max(0,Math.floor((h.clientHeight+.25*16*e.view.unit)/H)),!0)}let k=0;const W=()=>{clearTimeout(k),k=window.setTimeout(U,90)};let X;oh(()=>{try{d=new ky(a);const C=16*e.view.unit;d.resize(Math.round(r[0]*C),Math.round(r[1]*C))}catch{d=null}return Nt(g,!!d),X=new ResizeObserver(C=>{C.some(H=>H.target===h)&&W(),G()}),X.observe(f),X.observe(h),U(),G(),()=>{X?.disconnect(),clearTimeout(y),clearTimeout(k),d?.dispose()}}),Is(()=>{for(const C of[re(c),re(l),re(u)])C&&X?.observe(C);e.view,Lf().then(()=>{W(),G()})});var $=jy(),Z=pt($),oe=pt(Z);{var de=C=>{var H=zy(),B=pt(H);let ee;var j=wn(B,!0);Ut(()=>{ee=Zt(B,1,"clock svelte-mgilnm",null,ee,{combat:e.view.combat}),fn(j,e.view.clock)}),Et(1,H,()=>Li),Et(2,H,()=>jn),qe(C,H)};Di(oe,C=>{e.view.clock&&C(de)})}var ye=Rt(oe,2);Xn(ye,17,()=>e.area?[e.area]:[],C=>C.n,(C,H)=>{var B=_s(),ee=pt(B);{let j=Ht(()=>n(1));vh(ee,{tag:"p",get style(){return re(j)},children:(ae,ue)=>{var Q=Bf();Ut(()=>fn(Q,re(H).name)),qe(ae,Q)},$$slots:{default:!0}})}Et(1,B,()=>Li),Et(2,B,()=>jn),qe(C,B)});var Ue=Rt(ye,2);let nt;var ct=pt(Ue),Ve=pt(ct);let q;var K=pt(Ve);ar(K,C=>a=C,()=>a),ar(Ve,C=>Nt(o,C),()=>re(o));var ge=Rt(Ve,2);{var Ce=C=>{var H=sr(),B=er(H);zf(B,()=>e.view.held.uname,ee=>{var j=Gy();let ae;var ue=pt(j),Q=pt(ue),fe=wn(Q,!0),we=Rt(Q);{var Ee=le=>{var Le=sr(),D=er(Le);zf(D,()=>`${e.view.held.ammo.clip}/${e.view.held.ammo.reserve}`,ne=>{var se=Hy(),pe=wn(se);Ut(()=>fn(pe,`${e.view.held.ammo.clip??""} / ${e.view.held.ammo.reserve??""}`)),qe(ne,se)}),qe(le,Le)};Di(we,le=>{e.view.held.ammo&&le(Ee)})}Ut(()=>{ae=Zt(j,1,"tag svelte-mgilnm",null,ae,{bare:!re(v)}),fn(fe,e.view.held.name)}),Et(1,j,()=>cv),qe(ee,j)}),qe(C,H)};Di(ge,C=>{e.view.held&&C(Ce)})}ar(Ue,C=>Nt(c,C),()=>re(c));var Me=Rt(Ue,2);let Ge;Xn(Me,31,()=>re(S),({k:C,v:H})=>C,(C,H,B)=>{let ee=()=>re(H).v;var j=_s(),ae=pt(j);{let ue=Ht(()=>n(re(B)));hh(ae,{get label(){return ee().label},get value(){return ee().value},get tone(){return ee().tone},fine:!0,smooth:!0,get style(){return re(ue)}})}Et(1,j,()=>Li),Et(2,j,()=>jn),Fs(j,()=>Hs,null),qe(C,j)}),ar(Me,C=>Nt(l,C),()=>re(l));var Tt=Rt(Me,2);let I;Xn(Tt,31,()=>re(x),({k:C,v:H})=>C,(C,H,B)=>{let ee=()=>re(H).v;var j=_s(),ae=pt(j);{let ue=Ht(()=>re(B)%2?"transform: rotate(1.8deg)":"");gh(ae,{get label(){return ee().label},get tone(){return ee().tone},get style(){return re(ue)}})}Et(1,j,()=>fh),Et(2,j,()=>jn),Fs(j,()=>Hs,null),qe(C,j)});var it=Rt(Tt,2);let De;Xn(it,31,()=>re(w),({k:C,v:H})=>C,(C,H,B)=>{let ee=()=>re(H).v;var j=_s(),ae=pt(j);{let ue=Ht(()=>n(re(B)+3));Tv(ae,{get key(){return ee().key},get text(){return ee().text},get style(){return re(ue)}})}Et(1,j,()=>Li),Et(2,j,()=>jn),Fs(j,()=>Hs,null),qe(C,j)}),ar(it,C=>Nt(u,C),()=>re(u));var be=Rt(it,2);let ve;var ot=pt(be);Xn(ot,27,()=>re(A),({k:C,v:H})=>C,(C,H,B)=>{let ee=()=>re(H).v;var j=Vy(),ae=pt(j),ue=wn(ae,!0);Ut(Q=>{Pn(ae,Q),fn(ue,ee())},[()=>n(re(B)+1)]),Et(1,j,()=>Li),Et(2,j,()=>jn),Fs(j,()=>Hs,null),qe(C,j)});var _e=Rt(ot,2);Xn(_e,17,()=>e.view.voice.transmitting?[e.view.voice.transmitting]:[],C=>C.label+(C.tone??""),(C,H)=>{var B=_s(),ee=pt(B);{let j=Ht(()=>re(H).tone==="bad"?"bad":"ink");gh(ee,{get label(){return re(H).label},get tone(){return re(j)}})}Et(1,B,()=>fh),Et(2,B,()=>jn),qe(C,B)}),ar(Z,C=>f=C,()=>f);var Oe=Rt(Z,2),vt=pt(Oe);Xn(vt,31,()=>re(R),({k:C,v:H})=>C,(C,H,B)=>{let ee=()=>re(H).v;var j=Wy(),ae=pt(j);{let ue=Ht(()=>ee().value*100),Q=Ht(()=>n(re(B)+2));hh(ae,{small:!0,smooth:!0,get label(){return ee().name},get value(){return re(ue)},tone:"ink",fine:!0,get style(){return re(Q)}})}Et(1,j,()=>Li),Et(2,j,()=>jn),Fs(j,()=>Hs,null),qe(C,j)}),ar(vt,C=>h=C,()=>h);var dt=Rt(vt,2);Xn(dt,17,()=>e.skill?[e.skill]:[],C=>C.n,(C,H)=>{var B=Xy(),ee=pt(B),j=wn(ee);Ut(ae=>{Pn(ee,ae),fn(j,`+${re(H).name??""}`)},[()=>n(2)]),Et(1,B,()=>Li),Et(2,B,()=>jn),qe(C,B)});var b=Rt(dt,2);Xn(b,17,()=>e.view.vehicle?[e.view.vehicle]:[],C=>C.name,(C,H)=>{var B=_s(),ee=pt(B);vh(ee,{tag:"p",children:(j,ae)=>{var ue=Bf();Ut(()=>fn(ue,re(H).name)),qe(j,ue)},$$slots:{default:!0}}),Et(1,B,()=>Li),Et(2,B,()=>jn),qe(C,B)});var _=Rt(b,2);{var z=C=>{var H=Yy();Ut(()=>{Nr(H,"src",sv),Nr(H,"alt",e.view.url)}),qe(C,H)};Di(_,C=>{e.view.url&&C(z)})}Ut(()=>{nt=Zt(Ue,1,"held svelte-mgilnm",null,nt,{gone:!e.view.held}),q=Zt(Ve,1,"scrap svelte-mgilnm",null,q,{gone:!re(v)}),Pn(Ve,`width: ${r[0]}rem; height: ${r[1]}rem`),Ge=Zt(Me,1,"meters svelte-mgilnm",null,Ge,{none:!re(S).length}),I=Zt(Tt,1,"stamps svelte-mgilnm",null,I,{none:!re(x).length}),De=Zt(it,1,"keys svelte-mgilnm",null,De,{none:!re(w).length}),ve=Zt(be,1,"voice svelte-mgilnm",null,ve,{none:!re(A).length&&!e.view.voice.transmitting})}),qe(i,$),Ts()}function qy(i,e){ys(e,!0);const t=4e3,n=5e3;let r=wt(null),s="",a=wt(null),o=wt(null),c=0,l=0,u=0,f="",h=null,d=0,g=!1,v=null;const m=U=>Array.isArray(U)?U.filter(k=>k!==null&&typeof k=="object"):[],p=U=>U==null||U===!1?"":String(U),T=(U,k,W)=>Math.max(k,Math.min(W,Number(U)||0)),S=new Set(["ok","warn","bad"]),x=U=>S.has(U)?U:"ok";function w(U){const k=U;if(!k||typeof k!="object"||!k.uname)return null;const W={uname:p(k.uname),name:p(k.name)};return k.ammo&&typeof k.ammo=="object"&&(W.ammo={clip:Math.max(0,Math.round(Number(k.ammo.clip)||0)),reserve:Math.max(0,Math.round(Number(k.ammo.reserve)||0))}),W}function A(U){const k=U?.voice??{},W=k.transmitting;return{unit:T(U?.unit||1,.5,4),held:w(U?.held),meters:m(U?.meters).map(X=>({id:X.id,label:p(X.label),value:T(X.value,0,100),tone:x(X.tone)})),stamps:m(U?.stamps).map(X=>({label:p(X.label),tone:x(X.tone)})),clock:p(U?.clock),combat:!!U?.combat,keys:m(U?.keys).map(X=>({key:p(X.key),text:p(X.text)})),voice:{talking:(Array.isArray(k.talking)?k.talking:[]).map(p).filter(Boolean),transmitting:W&&typeof W=="object"&&W.label?W.tone==="bad"?{label:p(W.label),tone:"bad"}:{label:p(W.label)}:null},skills:m(U?.skills).map(X=>({name:p(X.name),value:T(X.value,0,1)})),vehicle:U?.vehicle&&typeof U.vehicle=="object"&&U.vehicle.name?{name:p(U.vehicle.name)}:null,url:p(U?.url),texts:U?.texts&&typeof U.texts=="object"&&!Array.isArray(U.texts)?U.texts:{}}}function R(U){d++,!g&&(g=!0,zs({t:"error",text:`hud view: ${U instanceof Error?U.stack??U.message:String(U)}`.slice(0,300)}))}function L(U){let k;try{k=A(U)}catch(Z){return R(Z)}const W=JSON.stringify(k);if(W===s)return;s=W,(!re(r)||re(r).unit!==k.unit)&&(document.documentElement.style.fontSize=`${16*k.unit}px`),Nt(r,k);const X=v;v=null,X?.();const $=d;Lf().then(()=>{d===$&&re(r)===k&&(h=k)})}function E(U,k){R(U);const W=h&&h!==re(r)?h:null;queueMicrotask(()=>{Nt(r,W),s=W?JSON.stringify(W):"",W?k():v=k})}function y(U){const k=JSON.stringify(U);k!==f&&(f=k,zs({t:"action",screen:"hud",action:"layout",args:U}))}oh(()=>{const U=tv(k=>{if(!(k.t==="key"||k.screen!=="hud")){if(k.t==="open"||k.t==="update")L(k.data);else if(k.t==="event"&&k.name==="area"){const W=p(k.data?.name);clearTimeout(c),Nt(a,W?{name:W,n:++u}:null,!0),W&&(c=window.setTimeout(()=>Nt(a,null),t))}else if(k.t==="event"&&k.name==="skill"){const W=p(k.data?.name);clearTimeout(l),Nt(o,W?{name:W,n:++u}:null,!0),W&&(l=window.setTimeout(()=>Nt(o,null),n))}}});return rv(),()=>{U(),clearTimeout(c),clearTimeout(l)}});var P=sr(),G=er(P);bg(G,{onerror:E},U=>{var k=sr(),W=er(k);{var X=$=>{Zy($,{get view(){return re(r)},get area(){return re(a)},get skill(){return re(o)},onlayout:y})};Di(W,$=>{re(r)&&$(X)})}qe(U,k)}),qe(i,P),Ts()}wg(qy,{target:document.getElementById("app")})})();
