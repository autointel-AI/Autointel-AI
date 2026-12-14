export function parseLicenseName(raw){
 if(!/ANSI\s|AAMVA/i.test(String(raw||"")))return "";
 const fields={};
 for(const line of String(raw||"").split(/[\r\n\x1e]+/)){
  const match=line.match(/^(?:DL|ID)?(DCS|DAC|DAD)([^\r\n]+)$/);
  if(match)fields[match[1]]=match[2].trim();
 }
 if(!fields.DAC||!fields.DCS)return "";
 return [fields.DAC,/^(NONE|NA|N\/A)$/i.test(fields.DAD||"")?null:fields.DAD,fields.DCS].filter(Boolean).join(" ");
}
