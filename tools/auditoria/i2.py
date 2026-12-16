import struct,json
b=open('/home/claude/wag/i2.raw','rb').read()
p=0
def i32():
    global p; v=struct.unpack_from('<i',b,p)[0]; p+=4; return v
def st():
    global p; n=i32(); s=b[p:p+n].decode('utf8','replace'); p+=n; p=(p+3)&~3; return s
p=28; st(); p+=12
nt=i32(); terms={}
for _ in range(nt):
    t=st(); tt=i32(); nl=i32(); L=[st() for _ in range(nl)]
    nf=i32(); p+=nf; p=(p+3)&~3
    nx=i32(); [st() for _ in range(nx)]
    terms[t]=L
p+=4  # CaseInsensitiveTerms
p+=4  # OnMissing
st()  # appname
nl=i32(); langs=[]
for _ in range(nl):
    n=st(); c=st(); fl=i32(); langs.append((n,c))
print(langs, len(terms))
json.dump({"langs":[l[0] for l in langs],"terms":terms},open('/home/claude/wag/volcado/i2.json','w'),ensure_ascii=False)
