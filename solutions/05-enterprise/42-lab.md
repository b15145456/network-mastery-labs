# 42｜802.1X、RADIUS 與 NAC：參考解答

**驗證狀態**：已執行：Python 3.12.16 合成事件分類 assertions；實際 AP/NAS/RADIUS 未驗證。

## 參考解答與設計取捨

參考判斷器（事件已經被正規化，不替代原始封包檢查）：
```python
def locate(result, desired, actual, offer):
    if result != 'Accept':
        return 'auth'
    if desired != actual:
        return 'nas'
    if not offer:
        return 'dhcp-path'
    return 'next-stage'
assert locate('Accept',40,40,False) == 'dhcp-path'
assert locate('Reject',70,None,False) == 'auth'
assert locate('Accept',40,30,True) == 'nas'
```
第一個案例確認 VLAN 40 的 trunk/bridge、DHCP relay、DHCP server scope 與回程封包；不能直接斷言是哪一段。第二案例先分析 RADIUS 拒絕原因與 EAP 方法，無需先改 DHCP。正向驗收 DORA、正確子網 IP、ARP、DNS 及應用存取；禁止無授權 client 進正式 VLAN。

## 掌握程度檢查答案

1. 否，還要授權套用、IP 與實際轉送。2. NAS session/role/VLAN、DHCP renew、舊 ARP/lease。3. MAC 可被仿冒，缺乏 EAP-TLS 憑證身分驗證。
