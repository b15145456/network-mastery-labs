# MTU、MSS 與 PMTUD：診斷大小封包差異：參考解答

~~~python
path=[1500,1280,1450]
def classify(version,size,feedback):
    total={4:20,6:40}[version]+8+size
    if total<=min(path):return 'OK'
    return 'TOO_BIG' if feedback else 'BLACK_HOLE'
for v,sizes,expected in [(4,[1200,1252,1253,1400],['OK','OK','TOO_BIG','TOO_BIG']),
                         (6,[1200,1232,1233],['OK','OK','TOO_BIG'])]:
    assert [classify(v,x,True) for x in sizes]==expected
    assert [classify(v,x,False) for x in sizes]==['BLACK_HOLE' if e=='TOO_BIG' else e for e in expected]
    print(v,sizes,expected,'MSS',min(path)-{4:20,6:40}[v]-20)
~~~
IPv4 MSS 1240，IPv6 MSS 1220。理由：以整條路徑最小 MTU 計算，不把 echo payload 當 IP total length。替代方案為實際多 hop 測試 DF/PTB；模型假定只有尺寸造成丟棄且回饋狀態固定。常見錯誤：忽略 options/tunnel overhead、僅以小 ping 成功斷言正常。
掌握檢查：1. 1208 bytes（1280-40-20-12）。2. 不行，小封包可能低於瓶頸 MTU。
驗證：Python 3.12.16 模型；實際 ICMP/PTB 與調整 MTU 尚未驗證。
