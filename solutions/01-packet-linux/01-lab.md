# Ethernet、ARP 與 VLAN：追蹤二層轉送：參考解答

以下 Python 3 模型可存為暫存檔執行，完成後刪除。
~~~python
membership={10:set('abt'),20:set('cdt')}
fdb={}
def forward(v,p,s,d):
    if p not in membership.get(v,set()):
        return 'DROP'
    fdb[v,s]=p
    target=fdb.get((v,d))
    if d=='*' or target is None:
        return ''.join(sorted(membership[v]-{p}))
    return target if target!=p else ''
frames=[(10,'a','M1','*'),(10,'b','M2','M1'),(10,'a','M1','M2'),
        (20,'c','M1','*'),(20,'t','M3','M1'),(20,'a','M9','*')]
results=[forward(*f) for f in frames]
assert results==['bt','a','b','dt','c','DROP']
assert fdb[10,'M1']=='a' and fdb[20,'M1']=='c'
assert (20,'M9') not in fdb
print(results,sorted(fdb.items()))
~~~
FDB 記 VLAN/MAC→port；主機收 ARP reply 後 cache 記 IP→MAC。模型以 set membership 避免跨 VLAN flood；真實設備需再查 PVID/tag。常見錯誤：按 destination 學習、忘記 VLAN key、拒絕前先學習。
掌握檢查：1. 仍廣播，目的 MAC 本來就是廣播。2. 不行，先修復 L2 membership。
驗證：Python 3.12.16 模型執行；未驗證實體 switch。
