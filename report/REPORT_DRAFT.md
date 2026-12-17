# 뇌전증 발작 억제를 위한 폐루프 신경조절 제어기 설계

**EEC3610 제어시스템설계 텀 프로젝트 보고서**
학번 / 이름: 12221521 / 임정빈

> 모든 수치와 그림은 제출한 `my_design_choices.m`, `task2~7` 파일과 `run_tasks_starter.m`을
> MATLAB R2025b에서 실행해 얻은 값이다. 그림은 `run_tasks_starter.m`의 "보고서용 그림" 절에서
> `starter_code/figures/`에 저장된다.

---

## 0. 설계 요약

| 항목 | 결정 | 근거 |
|---|---|---|
| Plant model | 6-state transfer function, $e = 0.0196$, fit 85.22 % | 극점만으로는 Bode 특징을 설명할 수 없고, 실수 영점을 넣어야 $e$가 0.5 수준에서 0.02로 줄어든다 |
| State-space form | Modal canonical form, $D = 0$ | `residue` 기반 partial fraction expansion |
| State feedback | LQR, $Q = \rho C^{\mathsf T}C$, $R = 1$, $\rho = 1000$ | 시험 펄스 $E_y$ 비 0.404 (≤ 0.45)를 만족하는 최소 grid 값이다 |
| Estimator | Full-order, Ackermann, 배수 2 | 배수 6은 배치 오차가 $10^{-10}$을 넘고, 배수 4는 잡음 민감도가 약 8배 크다 |
| Closed loop | 10개 극점 모두 open LHP (최대 실수부 −22.48) | Separation principle을 수치로 확인했다 |
| 이식 전 점검 | 통과 (`controller_submission.mat`) | Task 7 `check_submission` |

---

## Task 1 — 문제 정의

### (a) 신호와 상태의 의미

| 기호 | 의미 | 단위 |
|---|---|---|
| $u(t)$ | **Control input(제어 입력)**. 신경자극기가 시상(thalamus)의 DBS 전극에 흘리는 자극 전류이다. 제어기가 계산하며, 안전상 $\lvert u\rvert \le 40$ mA로 제한된다 | mA |
| $w(t)$ | **Disturbance(외란)**. 발작을 일으키는 구심성(afferent) 입력이다. 측정할 수도 예측할 수도 없으며 $B_w w$로 신경 상태에 들어온다 | — |
| $x(t)$ | **State(상태)**. 발작시작영역(seizure-onset zone) 뇌 조직 내부의 신경 상태(neural population activity)이다. 직접 측정할 수 없어 estimator로 추정해야 한다. 본 설계에서는 식별한 6차 모델의 modal coordinate이다 | — |
| $y(t) = Cx$ | **Output(출력)**. 피질 전극 위치의 잡음 없는 뇌파(ECoG) 전위이다. 발작 전 평균을 뺀 값이라 정상 상태에서 0 mV 부근이다 | mV |
| $v(t)$ | **Measurement noise(측정 잡음)**. 전극과 증폭기에서 생기는 센서 잡음이다 | mV |
| $y_m(t) = y + v$ | **Measured output(측정 출력)**. 피질 strip 전극이 실제로 기록하는 신호이며, 제어기가 사용할 수 있는 유일한 정보이다 | mV |

### (b) 제어 목표: Disturbance rejection(외란 제거)

이 장치의 최종 목적은 **disturbance rejection / sensitivity**에 해당한다.

- 장치가 없을 때 뇌는 정상 상태(0 mV 부근)에 있다. 문제는 외부에서 들어오는 발작 유발 입력 $w(t)$가 출력을 크고 반복적인 방전(그림 2)으로 바꾸는 것이다.
- 목표는 측정할 수 없는 $w$가 들어와도 출력 $y$를 기저선 0 mV 근처에 묶어 두는 것이다. 설계 요구사항의 출력 편차 에너지 비 $E_y^{\text{CL}}/E_y^{\text{OL}} \le 0.45$는 $w \to y$ 경로의 영향을 얼마나 줄였는지 재는 sensitivity 지표이다.
- 다른 목표와 비교하면 다음과 같다.
  - **Tracking(추종)**: 따라가야 할 0이 아닌 reference가 없다.
  - **Regulation(조절)**: 초기 상태를 0으로 되돌리는 문제와 비슷하지만, 핵심 위협은 초기 조건이 아니라 지속적으로 들어오는 외부 입력 $w$이다.
  - **Stability(안정성)**: 개루프가 이미 안정하다(Task 3(b)). 폐루프 안정성은 필수 전제 조건이지 최종 목적이 아니다.

---

## Task 2 — 전달함수와 SSM 구성

### (a) 측정 FRF의 Bode plot

![측정 FRF](../starter_code/figures/task2a_bode_measured.png)

Bode plot에서 관찰한 특징은 다음과 같다.

1. **저주파 이득**: 0.5–3 Hz(3–20 rad/s)에서 진폭비가 −28.3 dB로 평탄하다. 따라서 $g = 10^{-28.3/20} = 0.0385$ mV/mA이다.
2. **공진 peak 없음**: 진폭이 평탄부보다 위로 솟는 곳이 없다. 따라서 복소 극점의 damping ratio는 크다.
3. **위상과 진폭의 불일치**: 위상은 10 rad/s에서 이미 −12°, 31 rad/s에서 −45°인데, 진폭은 30 rad/s까지 1 dB도 떨어지지 않는다.
4. **완만한 고주파 기울기**: 100–250 rad/s에서 진폭 기울기가 약 −30 dB/dec로, 극점 2개(−40 dB/dec)보다도 완만하다. 이 구간에서 위상은 −85°에서 −140°까지 떨어진다.
5. **40 Hz 측정점**: 위상(−121.5°)이 바로 앞 점(−138.4°)보다 올라가 있다. 단조 감소 추세와 맞지 않으므로 측정 잡음이나 outlier로 판단했다.

### (b) 후보 전달함수

전달함수는 $G(s) = k \prod_i(s - z_i)/\prod_j(s - p_j)$이며, `build_candidate_tf`가 $G(0) = g$를 만족하도록 $k$를 정한다. 세 후보는 **nested** 구조로, 각 후보가 앞 후보의 극점을 모두 포함한다. 복소 극점은 natural frequency $\omega_n$과 damping ratio $\zeta$로 정했다: $s = -\zeta\omega_n \pm j\omega_n\sqrt{1-\zeta^2}$.

| 후보 | 극점 | 영점 | $g$ |
|---|---|---|---|
| 2-state | $(\omega_n, \zeta) = (31, 0.8)$ → $-24.8 \pm j18.6$ | 없음 | 0.0385 |
| 4-state | 2-state + $(156, 0.6)$ → $-93.6 \pm j124.8$ | 없음 | 0.0385 |
| 6-state | 4-state + $-21.5$, $-800$ | $-26, -26, -220, -220$ | 0.0385 |

각 극점과 영점의 근거는 다음과 같다.

- **$(31, 0.8)$ 복소 극점 쌍 (2-state)**: 특징 1–3에 근거한다. 진폭이 평탄부를 벗어나기 시작하고 위상이 −45°를 지나는 약 31 rad/s를 가장 낮은 꺾임 주파수로 읽었다. 특징 2(공진 peak 없음)에 따라 $\zeta = 0.8$로 큰 감쇠를 주었다.
- **$(156, 0.6)$ 복소 극점 쌍 (4-state)**: 특징 4에 근거한다. 100–250 rad/s에서 위상이 −85°에서 −140°로 추가로 떨어지는 더 높은 주파수의 꺾임을 설명한다. 이 구간에도 공진 peak가 없다.
- **실수 극점 $-21.5$와 이중 실수 영점 $-26$ (6-state, pole–zero doublet)**: 특징 3에 근거한다. 극점과 영점이 서로 가까워 진폭에는 거의 영향을 주지 않지만, 저주파에서 위상을 조금씩 보탠다. "위상 lag는 큰데 진폭은 평탄하다"는 특징은 극점만으로는 만들 수 없다.
- **이중 실수 영점 $-220$ (6-state)**: 특징 4에 근거한다. 영점 하나가 +20 dB/dec와 +90°를 보태므로, 100 rad/s 이후 진폭 기울기를 완만하게 하고 위상 하강을 −140° 부근에서 멈추게 한다.
- **실수 극점 $-800$ (6-state)**: 측정 대역(≤ 251 rad/s) 밖의 고주파 roll-off를 준다. 극점 6개와 영점 4개로 상대 차수(relative degree)가 2가 되어 모델이 엄밀히 고유(strictly proper)하다.

### (c) FRF 오차 비교와 차수 선택

![후보 비교](../starter_code/figures/task2c_bode_candidates.png)

| 후보 | 차수 | $e = \lVert \hat H - H\rVert / \lVert H\rVert$ |
|---|---|---|
| 2-state | 2 | 0.4915 |
| 4-state | 4 | 0.6085 |
| **6-state** | **6** | **0.0196** |

- **2-state**: 31 rad/s 이후 진폭과 위상이 측정보다 훨씬 빨리 떨어진다. 극점 하나는 진폭 기울기와 위상을 함께 바꾸므로(Bode gain–phase relation), 측정의 "큰 위상 lag + 평탄한 진폭"을 동시에 맞출 수 없다.
- **4-state**: 극점을 더해도 고주파 roll-off만 더 가팔라져 $e$가 오히려 커진다(0.49 → 0.61). 측정 기울기가 −40 dB/dec보다 완만하므로 극점만 추가하는 방향은 틀렸다.
- **6-state**: 실수 영점이 진폭 기울기와 위상을 보정해 $e$가 2-state의 약 1/25로 줄어든다.
- 차수를 올렸을 때 $e$가 크게 줄었으므로 **selected order = 6**을 선택했다.

### (d) 시간 영역 검증

![시간 영역 검증](../starter_code/figures/task2d_validation.png)

- `validation_time.mat`의 입력을 `lsim`으로 6-state 모델에 넣은 결과 **fit = 85.22 %** (≥ 80 %)로 요구 조건을 만족한다.
- 계단 응답의 크기와 속도, 7–10 s 정현파 burst의 진폭과 위상이 모두 일치한다.
- **Fit의 상한**: 기록의 측정 잡음 표준편차가 0.002 mV, 출력 표준편차가 0.0134 mV이므로, 잡음이 없는 완벽한 모델이라도 fit은 약 $100(1 - 0.002/0.0134) \approx 85$ %를 넘기 어렵다. 85.22 %는 이 noise floor에 도달한 값이다.

---

## Task 3 — Controllability와 Observability

### (a) Modal canonical form

`residue`로 $G(s) = \sum_j r_j/(s - p_j)$를 구한 뒤 다음과 같이 블록을 구성했다.

- **실수 극점** $p$: $A$ 블록 $= p$, $B = 1$, $C = r$이다.
- **복소 켤레 쌍** $\sigma \pm j\omega$, 유수 $r = a + jb$: 두 항의 합은 아래 식과 같다.

$$\frac{r}{s-p} + \frac{\bar r}{s-\bar p} = \frac{2a(s-\sigma) - 2b\omega}{(s-\sigma)^2 + \omega^2}$$

  블록 $A = \begin{bmatrix}\sigma & -\omega \cr \omega & \sigma\end{bmatrix}$, $B = [1;\ 0]$이면 $C(sI-A)^{-1}B = \dfrac{c_1(s-\sigma) + c_2\omega}{(s-\sigma)^2+\omega^2}$이므로 $C = [2a,\ -2b]$이다.

- 블록은 $\lvert p\rvert$ 오름차순으로 배치했다. SSM과 전달함수의 주파수응답 상대오차는 $3.3\times10^{-15}$로 두 표현이 일치한다.

### (b) 극점, 영점, 안정성

![극점-영점 지도](../starter_code/figures/task3b_pzmap.png)

- 극점 $\det(sI - A) = 0$: $-93.6 \pm j124.8$, $-24.8 \pm j18.6$, $-21.5$, $-800$
- 영점 $\det\begin{bmatrix} sI-A & -B \cr C & D\end{bmatrix} = 0$ (generalized eigenvalue): $-26, -26, -220, -220$
- Task 2의 6-state 전달함수와 극점·영점이 정확히 같다.
- 모든 극점의 실수부가 음수이므로 **개루프는 안정(open-loop stable)**하다.
- 가장 가까운 극점–영점 쌍은 극점 $-21.5$와 영점 $-26$이며, 상대 간격은 $\lvert p - z\rvert/\lvert p\rvert = 0.2093$이다.

### (c) Controllability와 observability 판정

$$\det\mathcal{C} = -1.68\times10^{33} \ne 0, \qquad \det\mathcal{O} = 7.76\times10^{31} \ne 0$$

두 determinant 모두 0이 아니므로 모델은 **controllable**이고 **observable**하다. 값의 절대 크기가 큰 이유는 $A^k$의 원소가 $\lvert p\rvert^k$(최대 $800^5$)로 커지기 때문이며, 판정 기준은 크기 자체가 아니라 0인지 아닌지이다.

### (d) Near pole–zero cancellation 시험

영점 $-26$ 하나를 극점 $-21.5$ 쪽으로 옮기면서(상대 간격 0.2 → 0.001), 목표 극점(개루프 극점의 실수부 × 1.2)에 대한 $K$와 $L$을 `place`로 구했다.

![근접 상쇄 시험](../starter_code/figures/task3d_cancellation_sweep.png)

| gap | $\lVert K\rVert$ | $\lVert L\rVert$ | $\det\mathcal{C}$ | $\det\mathcal{O}$ | $\lVert K\rVert^{\mathsf T}$ | $\lVert L\rVert^{\mathsf T}$ |
|---|---|---|---|---|---|---|
| 0.2 | 156.1 | 391.2 | $-1.68\times10^{33}$ | $7.77\times10^{31}$ | 391.2 | 156.1 |
| 0.05 | 156.1 | 503.9 | $-1.68\times10^{33}$ | $4.50\times10^{31}$ | 503.9 | 156.1 |
| 0.01 | 156.1 | 1869.7 | $-1.68\times10^{33}$ | $1.16\times10^{31}$ | 1869.7 | 156.1 |
| 0.001 | 156.1 | 18269 | $-1.68\times10^{33}$ | $1.23\times10^{30}$ | 18269 | 156.1 |

($\mathsf T$는 전치 SSM $(A^{\mathsf T}, C^{\mathsf T}, B^{\mathsf T})$를 뜻한다. 전치 SSM에서는 $\det\mathcal{C}$와 $\det\mathcal{O}$의 값이 서로 바뀐다.)

결과의 해석은 다음과 같다.

- **Modal SSM**: $B$는 1 또는 $[1;0]$으로 고정되고 유수가 $C$에 들어간다. 극점 $p_0$의 유수는 $r_0 \propto (p_0 - z)$이므로 영점이 다가오면 해당 $C$ 성분이 0으로 간다. 그 결과는 다음과 같다.
  - $\det\mathcal{O}$는 0에 접근하고 $\lVert L\rVert$은 발산한다. gap이 작은 구간(0.01 이하)에서는 $\det\mathcal{O} \propto \text{gap}$, $\lVert L\rVert \propto 1/\text{gap}$이 되어, gap이 1/10이 될 때 $\lVert L\rVert$이 약 10배가 된다(1870 → 18269).
  - $\det\mathcal{C}$와 $\lVert K\rVert$은 일정하다. $A$, $B$와 목표 극점이 그대로이기 때문이다.
- **전치 SSM**: $\mathcal{C}(A^{\mathsf T}, C^{\mathsf T}) = \mathcal{O}(A, C)^{\mathsf T}$이므로 역할이 정확히 바뀐다. $\det\mathcal{C} \to 0$이고 $\lVert K\rVert \to \infty$이다.
- 두 SSM은 전달함수가 같지만, 근접 상쇄가 controllability와 observability 중 어디에 나타나는지는 realization에 따라 달라진다. 이것이 **duality(쌍대성)**이다.

### (e) $\det\mathcal{C} = 0$, $\det\mathcal{O} = 0$이면 왜 불가능한가

- **Arbitrary pole placement**: Ackermann 공식 $K = [0\ \cdots\ 0\ 1]\ \mathcal{C}^{-1}\phi_d(A)$에는 $\mathcal{C}^{-1}$이 필요하다. (d)에서 $\det\mathcal{C} \to 0$일 때 $\lVert K\rVert \to \infty$가 되는 것이 그 극한이다. $\det\mathcal{C} = 0$이면 Kalman decomposition에서 uncontrollable mode가 존재하고, 그 고유값은 어떤 $K$를 써도 $A - BK$의 고유값으로 그대로 남는다. 입력 $u$가 그 mode에 전혀 닿지 않기 때문이다. 따라서 극점을 임의로 배치할 수 없다.
- **Full-state estimator**: 같은 논리를 dual system에 적용한다. $L = \phi_d(A)\ \mathcal{O}^{-1}[0\ \cdots\ 0\ 1]^{\mathsf T}$이고, $\det\mathcal{O} = 0$이면 unobservable mode의 고유값이 $A - LC$에 그대로 남는다. 그 mode는 출력 $y$에 흔적을 남기지 않으므로 측정값으로 추정 오차를 줄일 수 없다.
- 실무적 의미: 정확히 0이 아니더라도 근접 상쇄가 있으면 필요한 이득이 매우 커져, 포화와 잡음 증폭 때문에 실제로는 구현할 수 없게 된다.

---

## Task 4 — LQR 설계

### (a) $\rho$ grid와 LQR 이득

$\rho \in \lbrace 1, 3.16, 10, 31.6, 100, 316, 1000, 3162, 10^4 \rbrace$로 정했다(`logspace(0, 4, 9)`, decade당 2개). `design_lqr`는 `lqr(A, B, ρCᵀC, 1)`로 $K$를, `eig(A − BK)`로 폐루프 극점을 구한다.

| $\rho$ | 1 | 10 | 100 | 316 | 1000 | 3162 | $10^4$ |
|---|---|---|---|---|---|---|---|
| $\lVert K\rVert$ | 0.0267 | 0.266 | 2.56 | 7.48 | 19.89 | 46.94 | 100.9 |

### (b) $\rho$에 따른 폐루프 극점과 SRL

![SRL과 LQR 극점](../starter_code/figures/task4b_srl_poles.png)

회색 점은 SRL 방정식 $D(s)D(-s) + \rho N(s)N(-s) = 0$의 좌반면 근을 $\rho = 10^{-2}$에서 $10^{8}$까지 그린 궤적이고, 색 사각형은 `rho_grid`의 LQR 극점이다(파랑: 작은 $\rho$, 빨강: 큰 $\rho$). 두 결과가 일치한다.

- **$\rho \to 0$**: $D(s)D(-s)$가 지배하므로 근은 $D(s)D(-s)$의 근, 즉 개루프 극점과 그 거울상이다. 그중 좌반면 근이 선택되므로, 개루프가 안정한 이 모델에서는 **폐루프 극점이 개루프 극점에 머문다**. 자극이 비싸서 거의 제어하지 않는 경우에 해당한다($\rho = 1$에서 가장 느린 극점이 −21.50).
- **$\rho \to \infty$**: $N(s)N(-s)$가 지배한다.
  - 극점 4개(= 영점 수 $m$)는 $N(s)N(-s)$의 좌반면 근, 즉 **LHP 영점 $-26, -26, -220, -220$**으로 간다. 가장 느린 극점이 −21.5에서 −24.15($\rho = 10^4$)로 영점 −26에 다가가는 것이 보인다.
  - 나머지 $n - m = 2$개는 **Butterworth pattern**을 따라 무한대로 간다. SRL의 점근선 각도는 ±135°이며, 그림의 바깥쪽 가지가 왼쪽 위·아래로 뻗어 나가는 것이 이에 해당한다.
- 중간 $\rho$에서 $(31, 0.8)$ 극점 쌍은 실수축으로 내려와 두 실수 극점으로 갈라진다($\rho = 3162$에서 −36.4, −51.5).

### (c) 시험 외란 펄스 응답

모델 입력 채널에 20 mA 펄스(0.5–1.5 s)를 시험 외란으로 더하고, $u = -Kx$인 상태 피드백으로 3 s 동안 시뮬레이션했다. 개루프 기준값은 $K = 0$일 때의 $E_y^{\text{OL}}$이다.

![펄스 응답](../starter_code/figures/task4c_pulse_response.png)
![트레이드오프](../starter_code/figures/task4c_tradeoff.png)

| $\rho$ | $E_y/E_y^{\text{OL}}$ | $E_u$ [mA²·s] | peak $\lvert u\rvert$ [mA] | 40 mA 대비 여유 [mA] | 가장 느린 극점 실수부 |
|---|---|---|---|---|---|
| 1 | 0.9985 | 0.0002 | 0.016 | 39.98 | −21.50 |
| 10 | 0.9854 | 0.0214 | 0.157 | 39.84 | −21.52 |
| 100 | 0.8712 | 1.777 | 1.431 | 38.57 | −21.65 |
| 316 | 0.6814 | 12.18 | 3.730 | 36.27 | −21.92 |
| **1000** | **0.4038** | **53.18** | **7.723** | **32.28** | **−22.48** |
| 3162 | 0.1766 | 134.5 | 12.12 | 27.88 | −23.30 |
| $10^4$ | 0.0636 | 223.8 | 15.39 | 24.61 | −24.15 |

- $\rho$가 커질수록 $E_y$ 비는 줄고 $E_u$와 peak $\lvert u\rvert$는 커진다. LQR 비용 $J = \int(\rho y^2 + u^2)dt$의 trade-off가 그대로 나타난다.
- 펄스 응답에서 $\rho$가 커질수록 정상상태 출력이 작아진다(0.77 mV → $\rho = 1000$에서 0.49 mV → $\rho = 10^4$에서 0.19 mV). 대신 자극 전류는 커진다(0 → −7.3 mA → −15 mA).
- 가장 느린 극점은 $\rho$를 크게 키워도 −21.5에서 −24.2까지만 움직인다. 근처의 영점 −26이 그 극점을 붙잡고 있기 때문이다(SRL 해석).

### (d) $\rho$ 선택: $\rho = 1000$

- $\rho = 1000$은 시험 펄스에서 $E_y$ 비 ≤ 0.45를 만족하는 **가장 작은 grid 값**이다($E_y$ 비 0.404).
- 이 값을 고르면 요구 성능을 만족하면서 "필요 이상의 자극을 쓰지 않는다"는 목표를 지킬 수 있다. peak $\lvert u\rvert = 7.72$ mA로 40 mA 한계까지 32 mA의 여유가 있다.
- $\rho$를 더 키우면 시험 펄스에서는 $E_y$가 더 줄지만, 이득이 커지는 만큼 큰 외란에서 명령이 40 mA에 더 자주 걸린다. 실제 발작 기록(그림 2)의 출력은 약 10 mV로 시험 펄스 응답(0.8 mV)보다 10배 이상 크다. 큰 외란에서 포화 비율 ≤ 5 % 요구를 지키려면 이득을 필요 이상으로 키우지 않는 편이 유리하다(Task 6(b) 포화 시나리오 참고).
- 선택한 이득($\rho = 1000$)은 $\lVert K\rVert = 19.89$이고, 폐루프 극점은 $-22.48$, $-33.82 \pm j15.66$, $-95.02 \pm j127.86$, $-799.8$이다.

---

## Task 5 — Full-state estimator 설계

### (a) 추정기 목표 극점

제어기 극점 $p_c$의 실수부만 배수배하고 허수부는 유지했다: $p_e = \text{factor}\cdot\text{Re}(p_c) + j\ \text{Im}(p_c)$.

![추정기 목표 극점](../starter_code/figures/task5a_observer_poles.png)

| 배수 | 목표 극점 |
|---|---|
| 2 | $-44.96$, $-67.64 \pm j15.66$, $-190.0 \pm j127.9$, $-1599.6$ |
| 4 | $-89.92$, $-135.3 \pm j15.66$, $-380.1 \pm j127.9$, $-3199.3$ |
| 6 | $-134.9$, $-202.9 \pm j15.66$, $-570.1 \pm j127.9$, $-4798.9$ |

### (b) Ackermann 공식과 배치 정확도

$$L = \phi_d(A)\ \mathcal{O}^{-1}\begin{bmatrix}0 & \cdots & 0 & 1\end{bmatrix}^{\mathsf T}, \qquad \phi_d(s) = \prod_i (s - p_{e,i})$$

| 배수 | $\lVert L\rVert$ | 배치 상대 오차 | 판정 |
|---|---|---|---|
| 2 | $1.05\times10^{4}$ | $1.57\times10^{-12}$ | 사용 가능 |
| 4 | $1.10\times10^{6}$ | $2.54\times10^{-11}$ | 사용 가능 |
| 6 | $1.51\times10^{7}$ | $1.34\times10^{-10}$ | **제외** ($\ge 10^{-10}$) |

- MATLAB은 `Wo \ e_n`에서 "Matrix is close to singular (RCOND ≈ $1.5\times10^{-16}$)" 경고를 낸다. $\mathcal{O}$의 행 $CA^k$는 $\lvert p\rvert^k$로 커지는데, 이 모델의 극점 크기가 21.5에서 800까지 퍼져 있어 행 사이 크기 차이가 $800^5 \approx 3\times10^{14}$배에 이른다. 그래서 $\mathcal{O}$가 매우 ill-conditioned하다.
- 목표 극점을 멀리 둘수록 $\phi_d(A)$의 계수가 커지고(최대 약 $4800^6$), ill-conditioned한 $\mathcal{O}^{-1}$과 곱해지면서 반올림 오차가 증폭된다. 배수 6에서는 오차가 기준을 넘는다.
- 배수 2의 배치 오차는 $10^{-12}$ 수준이므로, 경고가 나오더라도 결과는 정확하다.

### (c) 초기 오차 수렴과 잡음 영향

오차 동역학 $\dot{\tilde x} = (A - LC)\tilde x - Lv$를 시뮬레이션했다(초기 오차 $0.15\cdot\mathbf{1}$, 잡음 표준편차 0.02 mV, 5 ms마다 갱신). 자극 명령에 들어가는 오차 성분은 $u = -K\hat x = -Kx + K\tilde x$의 $K\tilde x$이다.

![추정 오차](../starter_code/figures/task5c_estimation_error.png)

| 배수 | 1 % 정착 시간 $t_s$ [s] (잡음 없음) | 잡음 포함 오차 RMS ($t \ge 0.5$ s) | 잡음성 자극 RMS [mA] |
|---|---|---|---|
| **2** | 0.190 | **0.280** | **0.387** |
| 4 | 0.120 | 2.342 | 0.942 |
| 6 (제외) | 0.085 | 8.555 | 0.647 |

- **수렴 속도**: 추정기 극점이 빠를수록 초기 오차가 빨리 사라진다(오차 노름이 처음 값의 1 % 아래로 내려가 유지되는 시간 $t_s$: 0.19 s → 0.12 s → 0.085 s).
- **잡음 민감도**: 잡음은 $-Lv$ 항으로 들어오므로 그 영향은 $\lVert L\rVert$에 비례해 커진다. 배수를 2에서 4로 올리면 $\lVert L\rVert$이 약 100배가 되고, 잡음에 의한 추정 오차는 약 8.4배, 자극 전류의 잡음 성분은 약 2.4배가 된다.
- 배수 4에서는 잡음에 의한 정상상태 추정 오차(2.34)가 초기 추정 오차 크기($0.15\sqrt6 \approx 0.37$)보다 커진다. 추정기를 빠르게 해도 추정이 오히려 부정확해진다는 뜻이다.
- **선택: 배수 2**. 수렴은 1.6배 느리지만 잡음 민감도가 훨씬 작다. 배수 2에서도 추정기의 가장 느린 극점(−45.0)이 제어기의 가장 느린 극점(−22.5)보다 2배 빠르므로, separation principle 아래에서 Task 4의 응답을 크게 흐리지 않는다.

---

## Task 6 — 제어기와 추정기의 결합 및 폐루프 검증

### (a) 결합 시스템 극점

$$A_{\text{aug}} = \begin{bmatrix} A - BK & BK \cr 0 & A - LC\end{bmatrix}$$

![결합 시스템 극점](../starter_code/figures/task6a_augmented_poles.png)

- $A_{\text{aug}}$는 block upper-triangular이므로 고유값은 대각 블록 고유값의 합집합이다: $\det(sI - A_{\text{aug}}) = \det[sI - (A-BK)]\cdot\det[sI-(A-LC)]$.
- 수치로 확인하면, $\text{eig}(A_{\text{aug}})$와 $\text{eig}(A-BK)\cup\text{eig}(A-LC)$를 일대일로 짝지은 최대 거리가 **0**이다(부동소수점 수준에서 동일).
- 10개 극점의 최대 실수부는 **−22.48**로 모두 open LHP에 있으므로 **폐루프는 안정**하다. 이것이 $K$와 $L$을 따로 설계해도 되는 근거인 **separation principle**이다.

### (b) 출력 피드백 폐루프 시뮬레이션

플랜트, 추정기, 포화를 한 상태 벡터 $[x;\ \hat x]$로 묶어 RK4(적분 간격 0.5 ms)로 적분했다. 포화는 매 RK4 단계에서 적용하고, 추정기에는 요청 명령 $u$가 아니라 실제 명령 $u_{\text{actual}} = \text{sat}_{40}(u)$를 넣었다. 측정 잡음은 5 ms마다 갱신하고 그 사이에서는 유지했다.

![네 가지 상황](../starter_code/figures/task6b_scenarios.png)

| 상황 | $E_y$ | $E_y/E_y^{\text{OL}}$ | $E_u$ | peak $\lvert u\rvert$ [mA] | 포화 비율 | 회복 시간 [s] |
|---|---|---|---|---|---|---|
| initial ($x_0 = 0.2\cdot\mathbf 1$, $\hat x_0 = 0$) | 0.00142 | 0.743 | 0.428 | 5.84 | 0 | 0.020 |
| disturbance (20 mA, 0.5–1.5 s) | 0.183 | **0.313** | 78.5 | 9.43 | 0 | 0.020 |
| noise ($v$, 0.02 mV) | $3.3\times10^{-5}$ | — (개루프 출력 0) | 0.343 | 1.02 | 0 | — |
| saturation (150 mA, 0.5–1.5 s) | 17.73 | 0.538 | 1616 | **40.00** | **0.333** | 0.095 |

(회복 시간은 외란 종료 후 $\lvert y\rvert \le 0.12$ mV를 0.5 s 동안 유지하기 시작할 때까지의 시간이다.)

- **Initial**: 추정기 초기값이 틀려도($\hat x_0 = 0$) 추정 오차가 지수적으로 사라지고(약 0.7 s에 $10^{-12}$), 출력은 0.02 s 안에 회복 대역에 들어온다.
- **Disturbance**: $E_y$ 비가 0.313으로 상태 피드백(Task 4, 0.404)보다 오히려 작고, peak $\lvert u\rvert$는 9.43 mA로 더 크다. 추정기가 루프에 들어가면 루프 전달함수가 LQR과 달라지기 때문이다.
  - 외란이 들어가 있는 동안에는 추정 오차가 줄지 않고 약 1에서 유지된다. 추정기는 $w$를 모르므로, 오차 동역학 $\dot{\tilde x} = (A-LC)\tilde x + B_w w - Lv$의 $B_w w$ 항이 오차를 계속 만들어 내기 때문이다. 외란이 끝나면 오차는 $A - LC$의 속도로 사라진다.
- **Noise**: 잡음만 있을 때 출력 편차는 약 ±0.005 mV, 자극은 최대 1.02 mA로 작다. 배수 2로 $\lVert L\rVert$을 작게 둔 효과이다.
- **Saturation**: 요청 명령은 약 −83 mA까지 가지만 실제 명령은 −40 mA로 잘린다(외란 구간 1 s 동안 계속 포화, 비율 0.333). 명령이 실제로 포화되었으므로 외란 크기를 키워 다시 계산할 필요는 없었다.
  - 포화 중에도 추정기는 $u_{\text{actual}}$을 받으므로 $\hat x$가 실제 상태에서 크게 벗어나지 않는다(**observer windup 방지**). 외란이 끝난 뒤 0.095 s 만에 회복 대역에 들어온다.
  - 이 결과는 Task 4(d)에서 $\rho$를 필요 이상으로 키우지 않은 이유를 뒷받침한다. 외란이 충분히 크면 어떤 이득에서도 포화가 일어나며, 이득이 클수록 더 작은 외란에서부터 포화가 시작된다.

---

## Task 7 — 환자 이식 준비

`check_submission`은 다음 조건을 점검한다.

1. 설계 모델과 식별 모델이 모두 1–6차 SISO이고 $D = 0$이며, 모든 값이 유한한 실수이다.
2. $K$ (1×n), $L$ (n×1), observer poles (n개)의 크기가 맞고, $\rho > 0$이다.
3. 두 모델의 전달함수가 같다(`id_frf.mat` 주파수에서 상대오차 $< 10^{-6}$).
4. $K$가 $Q = \rho C^{\mathsf T}C$, $R = 1$인 LQR 해와 같다(상대오차 $\le 10^{-5}$).
5. $\text{eig}(A - LC)$가 observer poles와 같다(극점별 상대오차 $\le 10^{-5}$).
6. $\text{eig}(A - BK)$와 $\text{eig}(A - LC)$가 모두 좌반면에 있다.

틀린 $K$, 틀린 $L$, $D \ne 0$, 다른 모델, 불안정한 이득, $\rho = 0$을 넣으면 각각 거부되고, 상태 좌표만 바꾼 같은 모델은 통과하는 것을 확인했다.

**제어기 스펙 시트** (`task7_testbed.main()` 출력):

```
===== 제어기 스펙 시트 (closed-loop neuromodulation) =====
설계 모델      : 6차 SSM, 저주파 이득 0.0385 mV/mA
상태 피드백    : LQR, rho = 1000, ||K|| = 19.89
  제어기 극점  : -22.48+0i    -33.82+15.66i    -33.82-15.66i    -95.02+127.9i    -95.02-127.9i        -799.8+0i
추정기         : 감쇠율 배수 2, ||L|| = 1.053e+04, 배치 오차 1.57e-12
  추정기 극점  : -44.96+0i    -67.64+15.66i    -67.64-15.66i      -190+127.9i      -190-127.9i         -1600+0i
자극 한계      : |u| <= 40 mA
이식 전 점검   : true
제출 파일      : .../starter_code/controller_submission.mat
==========================================================
```

---

## 한계와 고찰

- **선형 모델의 유효 범위**: 모델은 작은 자극(0.5 mA)에 대한 주파수응답으로 식별했다. 실제 발작 출력은 약 10 mV의 spike 형태로, 식별 실험보다 수백 배 큰 신호이다. 이 영역에서는 뇌 조직이 비선형적으로 동작할 가능성이 크다. 따라서 Task 4–6의 성능은 선형 모델 기준이며, 실제 발작에서의 포화 비율과 회복은 별도 검증이 필요하다.
- **측정 대역 밖 동역학**: 실수 극점 −800은 측정 대역(≤ 251 rad/s) 밖에 있어 데이터로 정확히 정해지지 않는다. 이 극점은 제어기 극점(−799.8)과 추정기 극점(−1600)에 그대로 반영되므로, 실제 고주파 동역학과 다르면 성능이 달라질 수 있다.
- **Ill-conditioning**: Modal form에서 극점 크기가 넓게 퍼져 있어 $\mathcal{C}$, $\mathcal{O}$가 ill-conditioned하다. Ackermann 공식은 이 영향을 직접 받으므로, 빠른 추정기(배수 6)는 수치적으로 신뢰할 수 없었다.

---

## 부록. AI 활용 내역

| 사용 도구 | 활용 목적 | 활용한 부분 |
|---|---|---|
| Claude (Anthropic) | 과제 명세서와 starter code 분석, 작업 순서 계획 수립 | 전체 구성 |
| Claude (Anthropic) | Bode plot 해석과 후보 극점·영점 탐색 보조 (후보 구조와 nested 구성은 본인이 비교·결정) | Task 2 |
| Claude (Anthropic) | MATLAB 함수 구현 보조 (본인이 MATLAB에서 실행해 검증 값 확인) | Task 2–7 코드 |
| Claude (Anthropic) | $\rho$와 추정기 배수의 trade-off 비교 분석 보조 (선택 근거는 본인이 검토) | Task 4, Task 5 |
| Claude (Anthropic) | 보고서용 그림 코드 작성 보조 (본인이 MATLAB에서 생성·확인, 표시 형식 수정 요청) | 그림 전반 |
| Claude (Anthropic) | 보고서 초안 작성, 문장·문체 다듬기 (본인이 검토·수정) | 보고서 전반 |
