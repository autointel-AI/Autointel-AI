import assert from 'node:assert/strict';
import test from 'node:test';
import { readFileSync } from 'node:fs';
import { stripTypeScriptTypes } from 'node:module';
import vm from 'node:vm';

const apiSource=readFileSync(new URL('../api/autointel-ai-assistant.ts',import.meta.url),'utf8');
const copilotSource=readFileSync(new URL('../src/AICopilot.jsx',import.meta.url),'utf8');
const mockUrl='https://testqa.supabase.co';
const base={VERCEL_ENV:'preview',VITE_SUPABASE_URL:mockUrl,VITE_SUPABASE_PUBLISHABLE_KEY:'mock-publishable',AUTOINTEL_QA_EDGE_PROJECT_URL:mockUrl};
function prep(env,auth=true,upstreamStatus=200,upstreamBody={answer:'mock answer',conversationId:'mock-id',usage:{}}){
  const calls=[],clients=[];
  const source=stripTypeScriptTypes(apiSource.replace(/^import .*;$/gm,'').replace('export const config','const config').replace('export default async function handler','async function handler'),{mode:'strip'});
  const context=vm.createContext({process:{env},URL,AbortSignal,Response,console:{error:()=>{}},createClient:(url,key,options)=>{
    clients.push({url,key,options});
    return {auth:{getUser:async()=>auth?{data:{user:{id:'user'}},error:null}:{data:{user:null},error:new Error('invalid')}}};
  },getVercelOidcToken:()=>{throw Error('not expected in preview delegation')},fetch:async(url,options)=>{
    calls.push({url:String(url),options});return new Response(JSON.stringify(upstreamBody),{status:upstreamStatus});
  }});
  vm.runInContext(source,context);
  const call=async(token='user-session')=>{
    const out={status:0,body:null};
    const res={status(n){out.status=n;return this;},json(b){out.body=b;return this;}};
    await context.handler({method:'POST',headers:{authorization:token?'Bearer '+token:''},body:{organizationId:'org',question:'test'}},res);
    return out;
  };
  return {call,calls,clients};
}
test('QA preview delegates only to the matching authenticated Edge function',async()=>{
  const h=prep(base);let result=await h.call();
  assert.equal(result.status,200);assert.equal(result.body.answer,'mock answer');
  assert.equal(h.calls[0].url,mockUrl+'/functions/v1/autointel-ai-assistant');
  assert.equal(h.calls[0].options.headers.Authorization,'Bearer user-session');
  assert.equal(h.calls[0].options.headers.apikey,'mock-publishable');
  assert.equal(h.calls[0].options.redirect,'error');assert.equal(h.clients.length,1);
});
test('QA preview fails closed for wrong project, non-HTTPS origin, or URL path',async()=>{
  for(const dest of ['https://wrong.supabase.co','http://testqa.supabase.co',mockUrl+'/bad']){
    const h=prep({...base,AUTOINTEL_QA_EDGE_PROJECT_URL:dest});assert.equal((await h.call()).status,503);assert.equal(h.calls.length,0);
  }
});
test('QA preview keeps authentication and propagates upstream denials',async()=>{
  const noAuth=prep(base,false);assert.equal((await noAuth.call()).status,401);assert.equal(noAuth.calls.length,0);
  const absent=prep(base);assert.equal((await absent.call('')).status,401);assert.equal(absent.calls.length,0);
  const denied=prep(base,true,403,{error:'no workspace access'});
  assert.equal((await denied.call()).status,403);assert.equal(denied.calls.length,1);
});
test('production cannot activate the QA delegation even with the QA setting',async()=>{
  const h=prep({...base,VERCEL_ENV:'production'});
  assert.equal((await h.call()).status,503);assert.equal(h.calls.length,0);
});
test('unconfigured preview retains the existing Vercel API path',async()=>{
  const h=prep({...base,AUTOINTEL_QA_EDGE_PROJECT_URL:undefined});
  assert.equal((await h.call()).status,503);assert.equal(h.calls.length,0);
});
test('Copilot initializes every rendered workflow array, including invitations',()=>{
  const match=copilotSource.match(/const emptyWorkflow=\(\)=>\((\{[^;]+\})\);/);
  assert.ok(match,'shared empty workflow factory is missing');
  const workflow=vm.runInNewContext('('+match[1]+')');
  for(const key of ['tasks','documents','rentals','parts','team','invites','branches','approvals','schedules','notifications'])assert.ok(Array.isArray(workflow[key]),key);
  assert.match(copilotSource,/useState\(emptyWorkflow\)/);
  assert.match(copilotSource,/const next=emptyWorkflow\(\)/);
});
test('Copilot renders on the first owner render before workflow effects',async t=>{
  // In CI npm installs these existing project dependencies. Local dry-run environments may omit them.
  let React,renderToStaticMarkup,transformWithEsbuild;
  try{
    React=(await import('react')).default;
    ({renderToStaticMarkup}=await import('react-dom/server'));
    ({transformWithEsbuild}=await import('vite'));
  }catch(error){if(error?.code==='ERR_MODULE_NOT_FOUND'){t.skip('React/Vite dependencies not installed in isolated dry-run');return;}throw error;}
  const compiled=await transformWithEsbuild(copilotSource,'AICopilot.jsx',{loader:'jsx',jsx:'transform'});
  const code=compiled.code.replace(/^import .*;$/gm,'').replace(/export default function AICopilot/,'function AICopilot').replace(/export\s*\{[^}]*\};?/g,'');
  const sandbox={React,...React,console,component:null};
  vm.runInNewContext(code+'\ncomponent=AICopilot;',sandbox);
  const html=renderToStaticMarkup(React.createElement(sandbox.component,{org:{id:'org',name:'Test',organization_type:'dealer'},user:{id:'user'},supabase:{},role:'owner',permissions:null}));
  assert.match(html,/Employee invitations/);
});
