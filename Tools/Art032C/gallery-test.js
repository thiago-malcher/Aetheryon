const fs=require('fs'),vm=require('vm');
const html=fs.readFileSync('index.html','utf8');
const values={angle:'rosto',candidate:'A',mode:'raw'};
let nodes={};
function getElementById(k){
 if(!nodes[k]) nodes[k]={value:values[k],dataset:{},children:[],append(x){this.children.push(x)},setAttribute(){},style:{setProperty(){}}};
 return nodes[k]
}
const doc={getElementById,createElement(){return getElementById(Math.random())}};
const ctx={document:doc};
vm.runInNewContext(html.split('<script>')[1].split('</script>')[0],ctx);
let checked=new Set();
function test(url){if(!fs.existsSync(url))throw Error(url);checked.add(url)}
for(const key of 'ABC')for(const a of ['rosto','perfil','costas','frente'])for(const m of ['raw','tuned','diff']){
 nodes.angle.value=a;nodes.candidate.value=key;nodes.mode.value=m;
 nodes.mode.onchange();
 test(nodes.openL.href);test(nodes.openR.href)
}
for(let b of nodes.angles.children){
 b.onclick();
 for(let item of Object.values(nodes))if(item.innerHTML)for(let m of item.innerHTML.matchAll(/src="([^"]+)"/g))test(m[1]);
}
console.log('Imagens referenciadas pelo JS',checked.size)
