import csv
import math
from datetime import datetime
import tkinter as tk
from tkinter import ttk, messagebox
import serial
from matplotlib.figure import Figure
from matplotlib.backends.backend_tkagg import FigureCanvasTkAgg

puerto = serial.Serial("COM7", 115200, timeout=0.05)
puerto.reset_input_buffer()

N_SAMPLES = 256
FS_HZ = 100000.0

OPCIONES_ONDA = [
    "1 - Senoidal",
    "2 - Cuadrada",
    "3 - Triangular",
    "4 - Diente de sierra",
]

OPCIONES_AMP = [
    f"Nivel {i}/16  (~{1.65 * i / 16:.2f} Vp)" for i in range(1, 17)
]

OPCIONES_FREC = [
    "F1 - ~338 Hz  (8 ciclos)",
    "F2 - ~676 Hz  (16 ciclos)",
    "F3 - ~1351 Hz (32 ciclos)",
    "F4 - ~2703 Hz (64 ciclos)",
]

OPCIONES_ESCALA = [
    "Tensión (0 - 3.3 V)",
    "Cuentas ADC (0 - 4095)",
]

CODIGOS_FREC = [b"q", b"w", b"e", b"r"]

def fft_256_mag(voltajes):
    N = 256
    mean_v = sum(voltajes) / N
    re = [v - mean_v for v in voltajes]
    im = [0.0] * N

    j = 0
    for i in range(1, N):
        bit = N >> 1
        while j & bit:
            j ^= bit
            bit >>= 1
        j ^= bit
        if i < j:
            re[i], re[j] = re[j], re[i]

    length = 2
    while length <= N:
        ang = -2.0 * math.pi / length
        wlen_re = math.cos(ang)
        wlen_im = math.sin(ang)
        for i in range(0, N, length):
            w_re, w_im = 1.0, 0.0
            half = length // 2
            for k in range(half):
                u_re, u_im = re[i + k], im[i + k]
                v_re = re[i + k + half] * w_re - im[i + k + half] * w_im
                v_im = re[i + k + half] * w_im + im[i + k + half] * w_re
                re[i + k] = u_re + v_re
                im[i + k] = u_im + v_im
                re[i + k + half] = u_re - v_re
                im[i + k + half] = u_im - v_im
                w_re, w_im = w_re * wlen_re - w_im * wlen_im, w_re * wlen_im + w_im * wlen_re
        length <<= 1

    bins = 40
    freqs_khz = [(k * FS_HZ / N) / 1000.0 for k in range(bins)]
    mags = [(2.0 / N) * math.hypot(re[k], im[k]) for k in range(bins)]
    mags[0] = 0.0
    return freqs_khz, mags

root = tk.Tk()
root.title("Estación DSP Zybo Z7 | Generador Configurable + Osciloscopio + Espectro FFT")
root.geometry("1220x730")
root.configure(bg="#f4f6f9")

# --- Barra superior de controles ---
panel_ctrl = tk.Frame(root, bg="#e9edf2", padx=10, pady=10, relief=tk.RIDGE, bd=1)
panel_ctrl.pack(side=tk.TOP, fill=tk.X)

tk.Label(panel_ctrl, text="Onda:", bg="#e9edf2", font=("Segoe UI", 9, "bold")).grid(row=0, column=0, padx=(0, 4))
combo_onda = ttk.Combobox(panel_ctrl, values=OPCIONES_ONDA, state="readonly", width=18, font=("Segoe UI", 9))
combo_onda.current(0)
combo_onda.grid(row=0, column=1, padx=(0, 10))

tk.Label(panel_ctrl, text="Amplitud:", bg="#e9edf2", font=("Segoe UI", 9, "bold")).grid(row=0, column=2, padx=(0, 4))
combo_amp = ttk.Combobox(panel_ctrl, values=OPCIONES_AMP, state="readonly", width=19, font=("Segoe UI", 9))
combo_amp.current(15)
combo_amp.grid(row=0, column=3, padx=(0, 10))

tk.Label(panel_ctrl, text="Frecuencia:", bg="#e9edf2", font=("Segoe UI", 9, "bold")).grid(row=0, column=4, padx=(0, 4))
combo_frec = ttk.Combobox(panel_ctrl, values=OPCIONES_FREC, state="readonly", width=21, font=("Segoe UI", 9))
combo_frec.current(2)
combo_frec.grid(row=0, column=5, padx=(0, 10))

tk.Label(panel_ctrl, text="Escala Y:", bg="#e9edf2", font=("Segoe UI", 9, "bold")).grid(row=0, column=6, padx=(0, 4))
combo_escala = ttk.Combobox(panel_ctrl, values=OPCIONES_ESCALA, state="readonly", width=20, font=("Segoe UI", 9))
combo_escala.current(0)
combo_escala.grid(row=0, column=7, padx=(0, 10))

btn_demo = tk.Button(
    panel_ctrl, text="Demo Auto: OFF", bg="#d0d7de", fg="#111111",
    font=("Segoe UI", 9, "bold"), padx=8, relief=tk.GROOVE
)
btn_demo.grid(row=0, column=8, padx=(0, 8))

btn_export = tk.Button(
    panel_ctrl, text="Guardar CSV + PNG", bg="#0284c7", fg="#ffffff",
    font=("Segoe UI", 9, "bold"), padx=8, relief=tk.GROOVE
)
btn_export.grid(row=0, column=9)

# --- Barra de telemetria Hardware + Estado UART ---
lbl_dsp = tk.Label(
    root,
    text="Conectado a COM7 | Esperando tramas verificadas desde Zybo...",
    bg="#1e293b",
    fg="#f8fafc",
    font=("Consolas", 10, "bold"),
    pady=8,
)
lbl_dsp.pack(side=tk.TOP, fill=tk.X)

# --- Doble Grafica: Dominio del Tiempo + Dominio de la Frecuencia (FFT) ---
t_ms = [(i * 1000.0) / FS_HZ for i in range(N_SAMPLES)]
freqs_init, mags_init = fft_256_mag([1.65] * N_SAMPLES)

fig = Figure(figsize=(10.5, 5.6), dpi=100)
ax_time = fig.add_subplot(211)
ax_fft = fig.add_subplot(212)

linea_time, = ax_time.plot(t_ms, [1.65] * N_SAMPLES, color="#007acc", linewidth=1.5)
linea_dc = ax_time.axhline(1.65, color="#888888", linestyle="--", linewidth=0.9, label="Offset DC (1.65 V)")
ax_time.set_ylim(-0.1, 3.45)
ax_time.set_xlim(0, t_ms[-1])
ax_time.set_title("Dominio del Tiempo: Señal adquirida (Pmod DA2 -> Pmod AD1 @ 100 kHz)")
ax_time.set_xlabel("Tiempo (ms)")
ax_time.set_ylabel("Tensión (V)")
ax_time.legend(loc="upper right")
ax_time.grid(True, alpha=0.3)

linea_fft, = ax_fft.plot(freqs_init, mags_init, color="#d97706", linewidth=1.6, marker="o", markersize=3.5)
ax_fft.set_ylim(0, 1.85)
ax_fft.set_xlim(0, freqs_init[-1])
ax_fft.set_title("Dominio de la Frecuencia: Espectro FFT de 256 puntos (Armónicos)")
ax_fft.set_xlabel("Frecuencia (kHz)")
ax_fft.set_ylabel("Amplitud (V)")
ax_fft.grid(True, alpha=0.3)

fig.tight_layout(pad=1.6)
canvas = FigureCanvasTkAgg(fig, master=root)
canvas.get_tk_widget().pack(side=tk.TOP, fill=tk.BOTH, expand=True)

ultimas_muestras = [2048] * N_SAMPLES
ultimo_mav = 0
ultima_freq = 0
ultimo_periodo = 0
tramas_ok = 0

def redibujar_vista():
    modo_cuentas = (combo_escala.current() == 1)
    voltajes = [m * 3.3 / 4095.0 for m in ultimas_muestras]
    mav_volts = ultimo_mav * 3.3 / 4095.0

    if modo_cuentas:
        c_min, c_max = min(ultimas_muestras), max(ultimas_muestras)
        linea_time.set_ydata(ultimas_muestras)
        linea_dc.set_ydata([2048, 2048])
        linea_dc.set_label("Nivel medio DC (2048 cuentas)")
        ax_time.set_ylim(-150, 4250)
        ax_time.set_ylabel("Valor ADC (0 - 4095)")
        ax_time.legend(loc="upper right")

        lbl_dsp.config(
            text=(
                f"MAV HW: {ultimo_mav:4d} cuentas ({mav_volts:.3f} V) | "
                f"Freq HW: {ultima_freq:4d} Hz ({ultimo_periodo:3d} smp) | "
                f"ADC Min/Max: {c_min} / {c_max} | "
                f"UART OK: {tramas_ok}"
            )
        )
    else:
        v_min, v_max = min(voltajes), max(voltajes)
        v_pp = v_max - v_min
        v_rms = math.sqrt(sum((v - 1.65) ** 2 for v in voltajes) / N_SAMPLES)
        linea_time.set_ydata(voltajes)
        linea_dc.set_ydata([1.65, 1.65])
        linea_dc.set_label("Offset DC (1.65 V)")
        ax_time.set_ylim(-0.1, 3.45)
        ax_time.set_ylabel("Tensión (V)")
        ax_time.legend(loc="upper right")

        lbl_dsp.config(
            text=(
                f"MAV HW: {ultimo_mav:4d} ({mav_volts:.3f} V) | "
                f"Freq HW: {ultima_freq:4d} Hz ({ultimo_periodo:3d} smp) | "
                f"Vpp: {v_pp:.2f} V | Vrms: {v_rms:.2f} V | "
                f"UART OK: {tramas_ok}"
            )
        )

    _, mags = fft_256_mag(voltajes)
    linea_fft.set_ydata(mags)
    canvas.draw_idle()

def on_cambio_onda(event=None):
    idx = combo_onda.current()
    if 0 <= idx < 4:
        try:
            puerto.write(str(idx + 1).encode())
        except Exception:
            pass

def on_cambio_amp(event=None):
    idx = combo_amp.current()
    if 0 <= idx < 16:
        try:
            puerto.write(bytes([ord("A") + idx]))
        except Exception:
            pass

def on_cambio_frec(event=None):
    idx = combo_frec.current()
    if 0 <= idx < 4:
        try:
            puerto.write(CODIGOS_FREC[idx])
        except Exception:
            pass

def on_cambio_escala(event=None):
    redibujar_vista()

def on_toggle_demo():
    try:
        puerto.write(b"d")
    except Exception:
        pass

combo_onda.bind("<<ComboboxSelected>>", on_cambio_onda)
combo_amp.bind("<<ComboboxSelected>>", on_cambio_amp)
combo_frec.bind("<<ComboboxSelected>>", on_cambio_frec)
combo_escala.bind("<<ComboboxSelected>>", on_cambio_escala)
btn_demo.config(command=on_toggle_demo)

def exportar_captura():
    ts = datetime.now().strftime("%Y%m%d_%H%M%S")
    nombre_png = f"captura_dsp_{ts}.png"
    nombre_csv = f"captura_dsp_{ts}.csv"
    fig.savefig(nombre_png, dpi=150)
    with open(nombre_csv, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["Muestra", "Tiempo_ms", "ADC_cuentas", "Voltaje_V"])
        for i, val in enumerate(ultimas_muestras):
            w.writerow([i, f"{t_ms[i]:.3f}", val, f"{val * 3.3 / 4095.0:.4f}"])
    messagebox.showinfo("Captura guardada", f"Archivos guardados:\n- {nombre_png}\n- {nombre_csv}")

btn_export.config(command=exportar_captura)

def actualizar_datos():
    global tramas_ok, ultimas_muestras, ultimo_mav, ultima_freq, ultimo_periodo
    try:
        if puerto.in_waiting > 4000:
            puerto.reset_input_buffer()

        while puerto.in_waiting > 0:
            linea_txt = puerto.readline().decode(errors="ignore").strip()
            if linea_txt == "FRAME256":
                muestras = []
                for _ in range(N_SAMPLES):
                    dato = puerto.readline().decode(errors="ignore").strip()
                    if dato.isdigit():
                        muestras.append(int(dato))

                dsp_txt = puerto.readline().decode(errors="ignore").strip()
                if len(muestras) == N_SAMPLES and dsp_txt.startswith("DSP,"):
                    partes = dsp_txt.split(",")
                    if len(partes) >= 10:
                        mav_cnt    = int(partes[1])
                        freq_hz    = int(partes[2])
                        period_smp = int(partes[3])
                        onda_idx   = int(partes[5])
                        amp_lvl    = int(partes[6])
                        freq_idx   = int(partes[7])
                        demo_flag  = int(partes[8])
                        csum_rx    = int(partes[9])

                        csum_calc = 0
                        for m in muestras:
                            csum_calc ^= m
                        csum_calc ^= (mav_cnt ^ freq_hz ^ period_smp ^ onda_idx ^ amp_lvl ^ freq_idx)

                        if csum_calc == csum_rx:
                            tramas_ok += 1
                            ultimas_muestras = muestras
                            ultimo_mav = mav_cnt
                            ultima_freq = freq_hz
                            ultimo_periodo = period_smp

                            if demo_flag == 1:
                                btn_demo.config(text="Demo Auto: ON", bg="#22c55e", fg="#ffffff")
                                if 0 <= onda_idx < 4:
                                    combo_onda.current(onda_idx)
                                if 1 <= amp_lvl <= 16:
                                    combo_amp.current(amp_lvl - 1)
                                if 0 <= freq_idx < 4:
                                    combo_frec.current(freq_idx)
                            else:
                                btn_demo.config(text="Demo Auto: OFF", bg="#d0d7de", fg="#111111")

                            redibujar_vista()
                break
    except Exception:
        pass

    root.after(25, actualizar_datos)

def al_cerrar():
    try:
        puerto.close()
    except Exception:
        pass
    root.destroy()

root.protocol("WM_DELETE_WINDOW", al_cerrar)
root.after(50, actualizar_datos)
root.mainloop()