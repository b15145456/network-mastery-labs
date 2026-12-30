# Linux policy routing：依來源選擇出口：參考解答

~~~bash
set -eu
ip netns add f8
trap 'ip netns del f8' EXIT
ip -n f8 link add left type dummy
ip -n f8 link add right type dummy
ip -n f8 link set left up; ip -n f8 link set right up
ip -n f8 addr add 192.0.2.10/24 dev left
ip -n f8 addr add 198.51.100.10/24 dev right
ip -n f8 route add default via 192.0.2.1 dev left
ip -n f8 route add 198.51.100.0/24 dev right table 100
ip -n f8 route add default via 198.51.100.1 dev right table 100
get() { ip -n f8 route get 203.0.113.8 from "$1"; }
get 192.0.2.10 | grep 'dev left'
get 198.51.100.10 | grep 'dev left'
ip -n f8 rule add pref 100 from 198.51.100.10/32 table 100
ip -n f8 rule show
ip -n f8 route show table 100
get 198.51.100.10 | grep 'dev right'
get 192.0.2.10 | grep 'dev left'
ip -n f8 rule del pref 100
get 198.51.100.10 | grep 'dev left'
~~~
source rule 只影響指定 source；table 100 要帶 connected route 才使 next hop 一致可達。亦可用 fwmark，但需額外追查 mark 設定。常見錯誤：忘指定 pref、忘 connected route、把 dummy 介面視為可通的實體鏈路。trap 刪 namespace。
掌握檢查：1. 不一定，通常查後續規則；unreachable 等可終止。2. 不保證，對端 routing 與 filtering 獨立。
驗證：iproute2 6.15.0 語法參照；無 CAP_NET_ADMIN，Linux lookup/namespace 未實測。
