#!/bin/bash
# Убираем set -e, чтобы скрипт не падал при мелких ошибках

# Считываем число узлов. Если не задано, берем 10 по умолчанию.
TOTAL_NODES=${1:-10}

CYCLES=5000
PAYLOAD=1024
BIN_PATH="$(pwd)/node"

if [ "$TOTAL_NODES" -lt 2 ] || [ "$TOTAL_NODES" -gt 32 ]; then
    echo "Количество узлов должно быть в диапазоне от 2 до 32"
    exit 1
fi

if [ ! -f "$BIN_PATH" ]; then
    echo "$BIN_PATH не найден. Скомпилируй node.cpp"
    exit 1
fi

# === ЗАЩИТА ОТ СЛЕПОТЫ ТЕРМИНАЛА ===
# Перехватываем сигналы прерывания и завершения.
# Ждем, пока все фоновые процессы (sudo) завершатся, и только потом выходим.
cleanup() {
    echo -e "\n[run_all] Получен сигнал прерывания. Ждем завершения узлов..."
    # Ждем завершения всех дочерних процессов, чтобы sudo корректно 
    # восстановил настройки терминала (эхо)
    wait
    echo "[run_all] Все процессы завершены. Восстанавливаем терминал."
    # На всякий случай сбрасываем настройки терминала в стандартный режим
    stty sane 2>/dev/null || true
    exit 0
}
trap cleanup INT TERM HUP
# =====================================

rm -f exchange_node_*.csv
echo "Запускаем $TOTAL_NODES узлов (циклов: $CYCLES, payload: $PAYLOAD)..."

for i in $(seq 0 $((TOTAL_NODES-1))); do
    ip="10.0.0.$((i+1))"
    sudo ip netns exec node$i taskset -c $i $BIN_PATH -i $i -o $ip -t $TOTAL_NODES -n $CYCLES -p $PAYLOAD &
done

wait
echo "Все узлы завершили работу. CSV файлы в текущей папке."