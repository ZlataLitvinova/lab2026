#!/bin/bash
set -e

# Считываем число узлов. Если не задано, берем 10 по умолчанию.
TOTAL_NODES=${1:-10}

# Параметры задержки сети (например, "0.1ms 0.02ms" или "" для идеальной)
NET_DELAY=""

if [ "$TOTAL_NODES" -lt 2 ] || [ "$TOTAL_NODES" -gt 32 ]; then
    echo "Ошибка: количество узлов должно быть в диапазоне от 2 до 32"
    exit 1
fi

echo "Очистка старых netns и интерфейсов..."
# Удаляем namespace'ы
for ns in $(ip netns list | awk '{print $1}'); do
    if [[ $ns =~ ^node[0-9]+$ ]]; then
        sudo ip netns del "$ns" 2>/dev/null || true
    fi
done

# Удаляем bridge и все veth-интерфейсы
sudo ip link del br0 2>/dev/null || true
for i in $(seq 0 31); do
    sudo ip link del veth_h$i 2>/dev/null || true
    sudo ip link del veth_n$i 2>/dev/null || true
done

echo "Создаем bridge br0..."
sudo ip link add br0 type bridge mcast_snooping 0
sudo ip link set br0 up
sudo ip addr add 10.0.0.254/24 dev br0

echo "Создаем $TOTAL_NODES узлов..."
for i in $(seq 0 $((TOTAL_NODES-1))); do
    ip="10.0.0.$((i+1))"
    ns="node$i"
    veth_host="veth_h$i"
    veth_ns="veth_n$i"

    sudo ip netns add $ns
    sudo ip link add $veth_host type veth peer name $veth_ns
    sudo ip link set $veth_ns netns $ns
    sudo ip link set $veth_host master br0
    sudo ip link set $veth_host up

    sudo ip netns exec $ns ip link set lo up
    sudo ip netns exec $ns ip link set veth_n$i up
    sudo ip netns exec $ns ip addr add $ip/24 dev veth_n$i
    sudo ip netns exec $ns ip route add default via 10.0.0.254
    sudo ip netns exec $ns ip route add 224.0.0.0/4 dev veth_n$i

    if [ -n "$NET_DELAY" ]; then
        sudo ip netns exec $ns tc qdisc add dev veth_n$i root netem delay $NET_DELAY
    fi
done

echo "Готово (узлов: $TOTAL_NODES, mcast_snooping=0, delay='${NET_DELAY:-none}')."