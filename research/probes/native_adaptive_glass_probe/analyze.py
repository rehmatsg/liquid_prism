import subprocess, sys, json
# ROIs in pixels (x,y) centre; 6x6 averaged
ROIS = {'back':(700,1400),'glyphT':(1254,582),'bodyT':(1198,582),'glyphB':(1254,1711),'bodyB':(1198,1711),
        'glyphM':(1254,763),'bodyM':(1254,840),'title':(110,150)}
for b in range(8): ROIS['bit%d'%b]=(105+30*b,1017)
def series(path):
    names=list(ROIS)
    fc=';'.join('[0:v]crop=6:6:%d:%d,scale=1:1:flags=area,format=rgb24[o%d]'%(x-3,y-3,i) for i,(x,y) in enumerate(ROIS.values()))
    cmd=['ffmpeg','-v','error','-i',path,'-filter_complex',fc]
    outs=[]
    for i in range(len(names)):
        o=path+'.r%d.raw'%i
        cmd+=['-map','[o%d]'%i,'-f','rawvideo','-fps_mode','passthrough','-y',o]; outs.append(o)
    subprocess.run(cmd,check=True,stderr=subprocess.DEVNULL)
    pts=subprocess.run(['ffprobe','-v','error','-select_streams','v:0','-show_entries','frame=pts_time','-of','csv=p=0',path],capture_output=True,text=True).stdout.split()
    data={}
    for n,o in zip(names,outs):
        raw=open(o,'rb').read(); data[n]=[tuple(raw[i:i+3]) for i in range(0,len(raw),3)]
    n=min(len(pts),*(len(v) for v in data.values()))
    rows=[]
    for i in range(n):
        step=sum((1 if sum(data['bit%d'%b][i])>380 else 0)<<b for b in range(8))
        rows.append(dict(t=float(pts[i].strip(',')),step=step,**{k:data[k][i] for k in names if not k.startswith('bit')}))
    return rows
def luma(c): return round((0.2126*c[0]+0.7152*c[1]+0.0722*c[2]),1)
if __name__=='__main__':
    rows=series(sys.argv[1])
    json.dump(rows,open(sys.argv[1].replace('.mp4','.json'),'w'))
    print('frames',len(rows),'dur',round(rows[-1]['t'],2))
    print('t back glyphT bodyT glyphB bodyB')
    prev=None
    for i,r in enumerate(rows):
        key=(round(luma(r['back'])),round(luma(r['glyphT'])/8),round(luma(r['bodyT'])/4))
        if key!=prev and r['t']>3:
            print(round(r['t'],2),luma(r['back']),luma(r['glyphT']),luma(r['bodyT']),luma(r['glyphB']),luma(r['bodyB']))
        prev=key
