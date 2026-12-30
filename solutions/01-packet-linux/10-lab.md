# tc/netem：建立可測量的網路延遲：參考解答

~~~bash
set -eu
ip netns add f10a; ip netns add f10b
trap 'ip netns del f10a; ip netns del f10b' EXIT
ip link add f10a0 type veth peer name f10b0
ip link set f10a0 netns f10a; ip link set f10b0 netns f10b
ip -n f10a addr add 192.0.2.11/24 dev f10a0
ip -n f10b addr add 192.0.2.12/24 dev f10b0
ip -n f10a link set f10a0 up; ip -n f10b link set f10b0 up
probe(){ ip netns exec f10a ping -c 5 -W 1 192.0.2.12; }
echo baseline; probe
ip netns exec f10a tc qdisc add dev f10a0 root netem delay 50ms
echo A-egress; probe
ip netns exec f10b tc qdisc add dev f10b0 root netem delay 50ms
echo both-egress; probe
ip netns exec f10a tc -s qdisc show dev f10a0
ip netns exec f10b tc -s qdisc show dev f10b0
ip netns exec f10a tc qdisc del dev f10a0 root
ip netns exec f10b tc qdisc del dev f10b0 root
echo restored; probe
~~~
用各組 ping summary 的 avg 減 baseline。預期差值約 0 / 50 / 100 / 0ms，不是假設絕對精確。若不符合，核對 qdisc、ping 方向、VM CPU 負載。替代方式 ingress redirect IFB 有額外複雜度；本例雙端控制更簡單。常見錯誤：把單向 delay 直接乘二、把 loss 樣本過小當故障。
掌握檢查：1. 不能，機率樣本太小。2. 有，B→A request 未經 A egress，但 A→B reply 經 qdisc。
驗證：官方 tc-netem 語法；無 CAP_NET_ADMIN 或 ping，實際 RTT 測量未驗證。
