# Linux network namespace：搭建隔離二層網路

## 目標
用 netns/veth/bridge 建隔離 L2 拓樸，證明 frame 的可達性及 namespace 邊界。先備 [Lab 01](../01-lab/README.md)、[Lab 02](../02-lab/README.md)；60 分鐘。

## 教材
network namespace 具有獨立 interface、route、neighbor、socket、網路規則。veth pair 兩端像虛擬網線，發一端由另一端收。Linux bridge 是軟體 switch，可把多個 veth 接在同一 L2 domain。新建 interface 預設需 up。每個 namespace 內 bridge/FDB 等與 host 分開。
指令語法：ip netns add NAME，ip -n NAME link add DEV type bridge；ip link add A type veth peer name B；ip link set DEV netns NAME；ip -n NAME link set DEV up 或 master BR；ip -n NAME addr add IP/PREFIX dev DEV；ip netns exec NAME ping -c 2 IP、bridge fdb show；ip netns del NAME。全部在一次性 Linux VM（root/sudo），需要 iproute2、iputils-ping。別拿現有介面操作；先確認命名未占用。
例：ns A 的 pA 接 ns B 的 pB，兩端同 subnet 且 up 就可 ping；若移除 pB address，L2 link 還在但沒有目的 IP。若增加第三端，bridge 能使一對多互通。link 不 up、地址錯、veth 未接入 bridge 等，會造成同 subnet 不通；查看 link→address→neighbor→FDB，不先猜 firewall。

## 任務
建三個 namespace f7a、f7b、f7sw。a/b 各一個 veth，switch namespace 另一端都接 brlab。a=192.0.2.10/24,b=.20/24。驗收：a ping b 成功，a neighbor 解析 b 的 MAC，sw FDB 可見兩埠學到的 MAC。將 switch 一埠 down，觀察 ping 失敗，up 後復原。列證據並清理三個 ns。不可建 host bridge、改 host route/firewall；如 f7a 等名稱已存在，換一組新名稱。

## 掌握檢查
1. 兩 ns 可否同時 bind 相同 IP/port？
2. ping 無回應，但 bridge FDB 有對端 MAC，是否足以證明目的 IP 正常存在？

官方：[ip-netns](https://man7.org/linux/man-pages/man8/ip-netns.8.html)、[Linux bridge](https://docs.kernel.org/networking/bridge.html)。
