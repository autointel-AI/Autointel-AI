import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { stripTypeScriptTypes } from 'node:module';
import vm from 'node:vm';
import path from 'node:path';
import { test } from 'node:test';

const root = process.argv[2] || '.';
const modern = {
  SUPABASE_URL: 'https://qa.example.invalid',
  AI_GATEWAY_API_KEY: 'mock-model-key',
  SUPABASE_PUBLISHABLE_KEYS: JSON.stringify({default:'sb_publishable_mock'}),
  SUPABASE_SECRET_KEYS: JSON.stringify({default:'sb_secret_mock'}),
};
const legacy = {
  SUPABASE_URL: modern.SUPABASE_URL,
  AI_GATEWAY_API_KEY: modern.AI_GATEWAY_API_KEY,
  SUPABASE_ANON_KEY: 'mock-legacy-anon',
  SUPABASE_SERVICE_ROLE_KEY: 'mock-legacy-service',
};

function load(slug, env, validUser=true, denyMembership=false) {
  const source=readFileSync(path.join(root,'supabase/functions',slug,'index.ts'),'utf8')
    .split('\n').filter(line=>!line.startsWith('import ')).join('\n');
  const code=stripTypeScriptTypes(source,{mode:'strip'});
  let handler;
  const clients=[], queries=[];
  vm.runInNewContext(code,{
    Deno:{env:{get:(name)=>env[name]},serve:(fn)=>{handler=fn;}},
    createClient:(url,key,options)=>{
      clients.push({url,key,options});
      return {
        auth:{getUser:async()=>validUser?{data:{user:{id:'mock-user'}},error:null}:{data:{user:null},error:{message:'invalid'}}},
        from:(table)=>{
          queries.push(table);
          if (denyMembership && table==='organization_memberships') {
            const chain={select:()=>chain,eq:()=>chain,maybeSingle:async()=>({data:null,error:null})};
            return chain;
          }
          throw new Error('Unexpected database query: '+table);
        }
      };
    },
    URL,Response,Request,AbortSignal,
    fetch:()=>{throw new Error('Unexpected external network request')},
    console:{error:()=>{}}
  });
  const call=async(body={},token='mock-session')=>{
    const response=await handler(new Request('https://qa.example.invalid/functions/v1/'+slug,{
      method:'POST',headers:{...(token?{Authorization:'Bearer '+token}:{}),'Content-Type':'application/json'},body:JSON.stringify(body)
    }));
    return {status:response.status,body:await response.json()};
  };
  return {call,clients,queries};
}
const ai='autointel-ai-assistant', trial='create-workspace-with-trial';
test('AI: modern JSON key maps reach normal validation after auth',async()=>{
  const h=load(ai,modern); const r=await h.call();
  assert.equal(r.status,400);assert.equal(h.clients[0].key,'sb_publishable_mock');assert.equal(h.clients[1].key,'sb_secret_mock');assert.equal(h.queries.length,0);
  assert.equal(h.clients[0].options.global.headers.Authorization,'Bearer mock-session');
  assert.equal(h.clients[1].options.global,undefined);
});
test('AI: legacy keys remain compatible',async()=>{
  const h=load(ai,legacy); assert.equal((await h.call()).status,400);
  assert.equal(h.clients[1].key,'mock-legacy-service');
});
test('AI: malformed map safely falls back to legacy key',async()=>{
  const h=load(ai,{...legacy,SUPABASE_SECRET_KEYS:'{broken'}); assert.equal((await h.call()).status,400);
  assert.equal(h.clients[1].key,'mock-legacy-service');
});
test('AI: missing default fails closed without admin client',async()=>{
  const h=load(ai,{...modern,SUPABASE_SECRET_KEYS:'{"another":"sb_secret_mock"}'});
  const r=await h.call();assert.equal(r.status,503);assert.equal(r.body.error,'AI response storage is not configured.');assert.equal(h.clients.length,1);
});
test('AI: wrong key type in named map fails closed',async()=>{
  const h=load(ai,{...modern,SUPABASE_SECRET_KEYS:'{"default":"sb_publishable_mock"}'});assert.equal((await h.call()).status,503);assert.equal(h.clients.length,1);
});
test('AI: invalid user cannot initialize privileged writer',async()=>{
  const h=load(ai,modern,false);assert.equal((await h.call()).status,401);assert.equal(h.clients.length,1);assert.equal(h.queries.length,0);
});
test('AI: no token rejected before client setup',async()=>{
  const h=load(ai,modern);assert.equal((await h.call({},null)).status,401);assert.equal(h.clients.length,0);
});
test('AI: unauthorized workspace rejected before model or response writes',async()=>{
  const h=load(ai,modern,true,true);
  assert.equal((await h.call({organizationId:'fake-workspace',question:'test'})).status,403);
  assert.deepEqual(h.queries,['organization_memberships']);
});
test('Trial: modern key map reaches normal input validation',async()=>{
  const h=load(trial,modern); assert.equal((await h.call()).status,400); assert.equal(h.clients[0].key,'sb_secret_mock'); assert.equal(h.queries.length,0);
});
test('Trial: legacy service-role and singular compatibility retained',async()=>{
  for(const env of [legacy,{SUPABASE_URL:modern.SUPABASE_URL,SUPABASE_SECRET_KEY:'sb_secret_mock-singular'}]){
    const h=load(trial,env);assert.equal((await h.call()).status,400);assert.equal(h.clients.length,1);
  }
});
test('Trial: missing or malformed modern map fails closed',async()=>{
  for(const value of ['{}','{broken','{"default":42}','{"default":"sb_publishable_mock"}']){
    const h=load(trial,{SUPABASE_URL:modern.SUPABASE_URL,SUPABASE_SECRET_KEYS:value});assert.equal((await h.call()).status,503);assert.equal(h.clients.length,0);
  }
});
test('Trial: invalid user cannot reach workspace writes',async()=>{
  const h=load(trial,modern,false);assert.equal((await h.call()).status,401);assert.equal(h.queries.length,0);
});
test('AI: singular modern server key fallback is accepted',async()=>{
  const h=load(ai,{...modern,SUPABASE_SECRET_KEYS:undefined,SUPABASE_SECRET_KEY:'sb_secret_singular'});assert.equal((await h.call()).status,400); assert.equal(h.clients[1].key,'sb_secret_singular');
});
test('Both functions accept dedicated server-only fallback but reject a publishable key',async()=>{
  for (const slug of [ai,trial]) {
    const good=load(slug,{...modern,SUPABASE_SECRET_KEYS:undefined,AUTOINTEL_SERVER_SECRET_KEY:'sb_secret_isolated'}); assert.equal((await good.call()).status,400);
    const bad=load(slug,{...modern,SUPABASE_SECRET_KEYS:undefined,AUTOINTEL_SERVER_SECRET_KEY:'sb_publishable_wrong'}); assert.equal((await bad.call()).status,503);
  }
});
