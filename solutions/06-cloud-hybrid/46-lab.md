# 46｜網路自動化與組態漂移：參考解答

**驗證狀態**：已執行：Python 3.12.16 route plan assertions；未操作真實網路設備。

## 參考解答與設計取捨

最小模型：
```python
def plan(desired, observed):
    return (
        {k:v for k,v in desired.items() if k not in observed},
        {k:v for k,v in desired.items() if k in observed and v!=observed[k]},
        {k:v for k,v in observed.items() if k not in desired},
    )
d={'10.1.0.0/16':'192.0.2.1','10.2.0.0/16':'192.0.2.2'}
o={'10.1.0.0/16':'192.0.2.9','10.3.0.0/16':'192.0.2.3'}
assert plan(d,o)==({'10.2.0.0/16':'192.0.2.2'},{'10.1.0.0/16':'192.0.2.1'},{'10.3.0.0/16':'192.0.2.3'})
assert plan(d,d)==({},{},{})
assert o['10.1.0.0/16']=='192.0.2.9'
```
輸入 observed 必須已限定受管理且可移除的路由；對實際設備先核對 ownership 與 default route 保護規則。NETCONF 交易能力需由 hello capability 確認；實際設備差異、操作失敗與 concurrent change 必須額外處理。

## 掌握程度檢查答案

1. 不需。2. 使用 ownership/managed scope，禁止刪除未知項目。3. candidate 可先驗證尚未生效組態；confirmed commit 避免失去管理連線後永久留下錯誤變更（需裝置支援）。
