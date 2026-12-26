import { readFileSync } from 'node:fs';
import { stripTypeScriptTypes } from 'node:module';
import assert from 'node:assert/strict';
import vm from 'node:vm';
import test from 'node:test';

const edge=readFileSync(new URL('../supabase/functions/autointel-ai-assistant/index.ts',import.meta.url),'utf8');
const api=readFileSync(new URL('../api/autointel-ai-assistant.ts',import.meta.url),'utf8');
const code=stripTypeScriptTypes(edge.split('\n').filter(l=>!l.startsWith('import ')).join('\n'),{mode:'strip'});
function setup({role='owner',parts=true,member=true,partsError=false}={}){
  let handler;
  const reads=[],writes=[],modelRequests=[];
  function client(key){
    const privileged=key==='mock-service-role';
    return {auth:{getUser:async()=>({data:{user:{id:'mock-user'}},error:null})},from(table){
      let projection='',action='read',payload,filters={};
      const result=()=>{
        if(action==='write'){writes.push({table,privileged,payload});return {data:null,error:null}}
        reads.push({table,privileged,projection,filters:{...filters}});
        if(table==='organization_memberships')return {data:member?{role,organizations:{name:'Mock QA',subscription_enforcement_enabled:false,is_founding_owner:true}}:null,error:null};
        if(table==='organization_member_permissions')return {data:{permissions:{parts}},error:null};
        if(table==='ai_agent_profiles')return {data:{enabled:true,allowed_modules:['parts_inventory']},error:null};
        if(table==='ai_conversations')return {data:{id:'conversation'},error:null};
        if(table==='ai_usage_events')return {count:0,error:null};
        if(table==='parts_inventory'){
          if(privileged||projection.split(',').includes('unit_cost')||partsError)return {data:null,error:{message:'permission denied for table parts_inventory'}};
          return {data:[{sku:'MOCK-1',description:'Mock filter',on_hand:2,reorder_point:3,unit_cost:'protected-test-value'}],error:null};
        }
        if(table==='business_tasks')return {data:[],error:null};
        if(table==='ai_messages')return {data:[{role:'user',content:'Explain stock'}],error:null};
        throw new Error('Unexpected table '+table);
      };
      const q={select(p){projection=p;return q},insert(p){action='write';payload=p;return q},eq(k,v){filters[k]=v;return q},gte(){return q},limit(){return q},order(){return q},maybeSingle(){return Promise.resolve(result())},then(resolve,reject){return Promise.resolve(result()).then(resolve,reject)}};
      return q;
    }};
  }
  vm.runInNewContext(code,{Deno:{env:{get:k=>({AI_GATEWAY_API_KEY:'mock-gateway-key',SUPABASE_URL:'https://qa.example.invalid',SUPABASE_ANON_KEY:'mock-anon',SUPABASE_SERVICE_ROLE_KEY:'mock-service-role'})[k]},serve:fn=>handler=fn},createClient:(_url,key)=>client(key),URL,Response,Request,AbortSignal,console:{error(){}},fetch:async(url,options)=>{modelRequests.push({url,body:JSON.parse(options.body)});return new Response(JSON.stringify({choices:[{message:{content:'Mock response'}}],usage:{prompt_tokens:2,completion_tokens:3,total_tokens:5}}),{status:200})}});
  const call=async()=>{const r=await handler(new Request('https://qa.example.invalid',{method:'POST',headers:{Authorization:'Bearer mock-session','Content-Type':'application/json'},body:JSON.stringify({organizationId:'mock-org',conversationId:'conversation',question:'Explain stock'})}));return {status:r.status,body:await r.json()}};
  return {call,reads,writes,modelRequests};
}
test('both authenticated parts projections exclude protected unit cost',()=>{
  for(const source of [edge,api]){
    const match=source.match(/load\("(?:parts|parts_inventory)",\s*"parts_inventory",\s*\[([^\]]+)\]/);
    assert.ok(match);assert.ok(match[1].includes('"on_hand"'));assert.ok(!match[1].includes('"unit_cost"'));
    assert.ok(source.includes('Parts inventory unit costs are not included'));
  }
});
for(const role of ['owner','staff']){
  test(role+' AI parts context reaches model without bypassing column permissions',async()=>{
    const app=setup({role});const r=await app.call();assert.equal(r.status,200);assert.equal(r.body.answer,'Mock response');
    const partsRead=app.reads.find(q=>q.table==='parts_inventory');assert.equal(partsRead.privileged,false);assert.equal(partsRead.filters.organization_id,'mock-org');
    const prompt=app.modelRequests[0].body.messages[0].content;
    assert.ok(prompt.includes('MOCK-1'));assert.ok(!prompt.includes('protected-test-value'));assert.ok(prompt.includes('Parts inventory unit costs are not included'));
    assert.equal(app.writes.filter(w=>w.table==='ai_messages'&&w.payload.role==='assistant'&&w.privileged).length,1);
  });
}
test('missing parts permission fails before model call',async()=>{const app=setup({role:'staff',parts:false});assert.equal((await app.call()).status,403);assert.equal(app.modelRequests.length,0)});
test('nonmember fails before model call',async()=>{const app=setup({member:false});assert.equal((await app.call()).status,403);assert.equal(app.modelRequests.length,0)});
test('database read failure remains explicit without privileged retry or model call',async()=>{const app=setup({partsError:true});const r=await app.call();assert.equal(r.status,500);assert.equal(app.modelRequests.length,0);assert.equal(app.reads.filter(q=>q.table==='parts_inventory').length,1)});
