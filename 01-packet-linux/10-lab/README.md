# tc/netem：建立可測量的網路延遲

## 目標
能用 egress qdisc 注入延遲並量化 RTT、解釋方向性與失效條件。先備 [Lab 07](../07-lab/README.md)；45–60 分鐘。

## 教材
Linux tc 管理 qdisc、class、filter。netem 是模擬 delay、loss、reordering 等的 qdisc；常用 root egress qdisc，只影響該 interface 出站方向，不直接改 ingress。延遲 40ms 加於一端 egress，雙向 RTT 約增加 40ms，不是 80ms；兩端各 40ms 才約增 80ms。tc -s qdisc show dev DEV 顯示 packet/drop 等證據；ping 結果是 RTT，不等於單向 delay。Loss 模擬為機率，少量封包不保證精確比率，真實 delay 受 scheduler/timer/jitter 影響。
例：一對 veth baseline RTT 0.2ms，A egress 加 25ms，RTT 約 25ms；B 也加 25ms 約 50ms。若要模擬 bandwidth bottleneck，需另外 rate/queue 管理；netem delay 不等價真實壅塞。
語法在 namespace：ip netns exec NS tc qdisc add dev DEV root netem delay 40ms；tc qdisc replace ...；tc -s qdisc show dev DEV；tc qdisc del dev DEV root。請在一次性 VM 的新 veth 測試；別改宿主網卡 root qdisc。

## 任務
建 f10a/f10b，veth a0/b0，分別 192.0.2.11/24 與 .12/24（Lab 07 操作）。以 ping -c 5 測 baseline，再 A egress 加 50ms、雙端 egress 都加 50ms、刪除兩個 root qdisc 後重測。
驗收：四組 RTT median 或 summary avg；單端增加約 50ms，雙端約 100ms，允許 VM scheduler 誤差 ±20ms（超過要報告證據）。列 tc -s qdisc 與哪端設置；最後兩端恢復 baseline。需 root VM、iproute2、iputils-ping。刪 ns 清理；命名衝突先改名。

## 掌握檢查
1. A egress loss=10% 只 ping 5 次皆成功，能否認定 netem 無效？
2. netem 只設 A root，B 主動 ping A 還會受 delay 影響嗎？哪方向？

官方：[tc-netem](https://man7.org/linux/man-pages/man8/tc-netem.8.html)。
