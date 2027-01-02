import { readFileSync } from 'node:fs';
import { stripTypeScriptTypes } from 'node:module';
import vm from 'node:vm';
import test from 'node:test';
import assert from 'node:assert/strict';
const source=stripTypeScriptTypes(readFileSync(new URL('../supabase/functions/organization-employees/index.ts', import.meta.url),'utf8').replace(/^import .*;\n/,''),{mode:'strip'});
const origin='https://autointel-ai-production-a98kf3t1r-auto-29e4.vercel.app';
function setup({role='owner',valid=true,env={},service=false,fail=false}={}) {
  const calls=[];
  let handler;
  const user={id:'user-one',email:'owner@example.test'};
  function query(table){
    const filters={};
    let cols;
    const q={
      select(c){cols=c;return q},
      eq(k,v){filters[k]=v;return q},
      order(){return q},limit(){return q},
      maybeSingle(){calls.push({table,filters:{...filters},cols});return Promise.resolve({data:role?{role}:null,error:null})},
      then(resolve,reject){calls.push({table,filters:{...filters},cols});const data=table==='organization_memberships'?[{id:'m1',user_id:'user-one',role:'owner'},{id:'m2',user_id:'user-two',role:'staff'}]:[];return Promise.resolve({data,error:fail?'read failure':null}).then(resolve,reject)}
    };
    return q;
  }
  const client={auth:{getUser:async()=>({data:{user:valid?user:null},error:valid?null:'invalid'})},from:query};
  const keys={SUPABASE_URL:'https://example.test',SUPABASE_PUBLISHABLE_KEYS:JSON.stringify({default:'sb_publishable_test'}),...(service?{SUPABASE_SECRET_KEYS:JSON.stringify({default:'sb_secret_test'})}:{}),...env};
  vm.runInNewContext(source,{URL,Response,Request,Deno:{env:{get:k=>keys[k]},serve:f=>handler=f},createClient:(url,key,opts)=>{calls.push({url,key,opts});return client},console});
  const request=(body={},opts={})=>handler(new Request('https://example.test',{method:opts.method||'POST',headers:{origin:opts.origin||origin,...(opts.noAuth?{}:{Authorization:'Bearer test-token'}),'Content-Type':'application/json'},...((opts.method==='OPTIONS')?{}:{body:JSON.stringify(body)})}));
  return {calls,request};
}
test('QA preview preflight permits only approved host',async()=>{const {request}=setup();const r=await request({}, {method:'OPTIONS'});assert.equal(r.status,200);assert.equal(r.headers.get('access-control-allow-origin'),origin);assert.equal((await request({}, {method:'OPTIONS',origin:'https://attacker.vercel.app'})).status,403)});
test('requires authentication',async()=>{const {request,calls}=setup();assert.equal((await request({action:'list',organization_id:'org-one'},{noAuth:true})).status,401);assert.equal(calls.length,0)});
test('invalid session does not query data',async()=>{const {request,calls}=setup({valid:false});assert.equal((await request({action:'list',organization_id:'org-one'})).status,401);assert.equal(calls.length,1)});
test('nonmembers and staff cannot use RLS directory fallback',async()=>{for(const role of [null,'staff']){const {request,calls}=setup({role});assert.equal((await request({action:'list',organization_id:'org-one'})).status,403);assert.equal(calls.length,2)}});
test('owner read uses JWT and explicit organization filters without inventing contacts',async()=>{const {request,calls}=setup();const r=await request({action:'list',organization_id:'org-one'});assert.equal(r.status,200);const data=await r.json();assert.equal(data.members.length,2);assert.equal(data.members[0].email,'owner@example.test');assert.equal(data.members[1].email,'Email unavailable');assert.equal(data.contact_details_available,false);assert.equal(calls[0].key,'sb_publishable_test');assert.equal(calls[0].opts.global.headers.Authorization,'Bearer test-token');for(const c of calls.slice(1))assert.equal(c.filters.organization_id,'org-one');assert.equal(calls[1].filters.user_id,'user-one')});
test('fallback rejects writes and invite acceptance',async()=>{for(const action of ['invite','accept','set_permissions','change_title']){const {request,calls}=setup();assert.equal((await request({action,organization_id:'org-one'})).status,503);assert.equal(calls.length,1)}});
test('query failure is explicit, not empty dashboard success',async()=>{const {request}=setup({fail:true});assert.equal((await request({action:'list',organization_id:'org-one'})).status,500)});
test('modern default secret uses normal privileged path',async()=>{const {request,calls}=setup({service:true});assert.equal((await request({action:'list'})).status,400);assert.equal(calls[0].key,'sb_secret_test');assert.equal(calls[0].opts.global,undefined)});
test('unrecognized secret map key cannot confer privilege',async()=>{const {request,calls}=setup({env:{SUPABASE_SECRET_KEYS:JSON.stringify({default:'sb_publishable_wrong'})}});assert.equal((await request({action:'invite',organization_id:'org-one'})).status,503);assert.equal(calls[0].key,'sb_publishable_test')});
