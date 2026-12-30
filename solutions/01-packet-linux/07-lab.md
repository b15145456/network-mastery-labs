# Linux network namespace：搭建隔離二層網路：參考解答

在無同名物件的一次性 Linux VM，用 root shell 執行。先逐一核對 ip netns list 與 ip link show。
~~~bash
set -eu
for n in f7a f7b f7sw; do ip netns add "$n"; done
trap 'ip netns del f7a; ip netns del f7b; ip netns del f7sw' EXIT
ip link add f7pa type veth peer name f7sa
ip link set f7pa netns f7a; ip link set f7sa netns f7sw
ip link add f7pb type veth peer name f7sb
ip link set f7pb netns f7b; ip link set f7sb netns f7sw
ip -n f7sw link add brlab type bridge
ip -n f7sw link set brlab up
for i in f7sa f7sb; do ip -n f7sw link set "$i" master brlab; ip -n f7sw link set "$i" up; done
ip -n f7a addr add 192.0.2.10/24 dev f7pa
ip -n f7b addr add 192.0.2.20/24 dev f7pb
ip -n f7a link set f7pa up; ip -n f7b link set f7pb up
ip netns exec f7a ping -c 2 -W 1 192.0.2.20
ip -n f7a neigh show
ip netns exec f7sw bridge fdb show br brlab
ip -n f7sw link set f7sb down
if ip netns exec f7a ping -c 2 -W 1 192.0.2.20; then exit 1; fi
ip -n f7sw link set f7sb up
ip netns exec f7a ping -c 2 -W 1 192.0.2.20
~~~
預期正常 ping 收到 reply、FDB dynamic 有兩個端點 MAC、down 無回應、up 後恢復。trap 清 ns/veth；若 setup 中斷，僅手動移除自己建立的 f7* 物件。用 namespace 放 bridge 比 host bridge 更能隔離。常見錯誤：bridge 或 port 沒 up、peer 放錯 ns、把 L2 FDB 當 L3 neighbor cache。
掌握檢查：1. 可以，各自有 socket namespace。2. 不足，FDB 僅 MAC 學習，IP/防火牆仍可能異常。
驗證：iproute2 6.15.0 官方語法參照；本環境無 CAP_NET_ADMIN、ping，實際拓樸未驗證。
