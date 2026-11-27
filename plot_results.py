#!/usr/bin/env python3
import sys
import pandas as pd
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

def main():
    if len(sys.argv) < 2:
        print("usage: plot_results.py <csv_file>")
        sys.exit(1)

    csv_file = sys.argv[1]
    df = pd.read_csv(csv_file)

    # Отбрасываем потери (time_us == -1)
    valid = df[df["time_us"] > 0].copy()
    total = len(df)
    ok = len(valid)
    lost = total - ok

    if ok == 0:
        print(f"{csv_file}: нет валидных замеров (все потеряны)")
        sys.exit(1)

    times = valid["time_us"].values
    cycles = valid["cycle"].values

    mean   = times.mean()
    median = pd.Series(times).median()
    p95    = pd.Series(times).quantile(0.95)
    p99    = pd.Series(times).quantile(0.99)
    p999   = pd.Series(times).quantile(0.999)
    mx     = times.max()
    above  = (times > 200).sum()

    print(f"=== {csv_file} ===")
    print(f"Всего циклов: {total}, валидных: {ok}, потеряно: {lost}")
    print(f"Среднее:  {mean:.1f} us")
    print(f"Медиана:  {median:.1f} us")
    print(f"p95:      {p95:.1f} us")
    print(f"p99:      {p99:.1f} us")
    print(f"p99.9:    {p999:.1f} us")
    print(f"Максимум: {mx:.1f} us")
    print(f"Выше 200 us: {above} циклов ({100.0*above/ok:.2f}%)")

    # График 1: временной ряд
    fig1, ax1 = plt.subplots(figsize=(12, 5))
    ax1.vlines(cycles, 0, times, linewidth=0.5, color="steelblue")
    ax1.axhline(y=200, color="red", linestyle="--", label="Уровень 200 мкс")
    ax1.set_xlabel("Номер цикла")
    ax1.set_ylabel("Время (мкс)")
    ax1.set_title(f"Время выполнения по циклам [{csv_file}]")
    ax1.set_ylim(bottom=0)
    ax1.legend()
    ax1.grid(True, alpha=0.3)
    out1 = csv_file.replace(".csv", "_timeseries.png")
    fig1.tight_layout()
    fig1.savefig(out1, dpi=120)
    plt.close(fig1)
    print(f"Сохранено: {out1}")

    # График 2: гистограмма
    fig2, ax2 = plt.subplots(figsize=(10, 5))
    
    # Автоматический шаг: если разброс маленький — шаг 5, если большой — 20
    if mx < 300:
        bin_step = 5
    else:
        bin_step = 20
    bins = np.arange(0, max(mx * 1.1, 250), bin_step)
    
    ax2.hist(times, bins=bins, color="steelblue", edgecolor="black")
    ax2.axvline(x=200, color="red", linestyle="--", label="200 мкс")
    ax2.set_xlabel("Время (мкс)")
    ax2.set_ylabel("Количество циклов")
    ax2.set_title(f"Гистограмма задержек [{csv_file}]")
    ax2.legend()
    ax2.grid(True, alpha=0.3)
    out2 = csv_file.replace(".csv", "_hist.png")
    fig2.tight_layout()
    fig2.savefig(out2, dpi=120)
    plt.close(fig2)
    print(f"Сохранено: {out2}")

if __name__ == "__main__":
    main()
