# 뇌전증 발작 억제를 위한 폐루프 신경조절(Closed-Loop Neuromodulation) 제어기 설계: 주파수응답 식별, LQR 상태 피드백, 전차수 추정기

**2026학년도 2학기 | 텀 프로젝트 과제 명세서(TERM PROJECT SPECIFICATION) | EEC3610 제어시스템설계**  
인하대학교 전기전자공학부 | 담당교수: 이지호 조교수 | 총점: 100점

---

## 1. Overview

### 사전지식

전체 뇌전증(epilepsy) 환자 중 약 30%는 약물이 효과가 없는 **약물 저항성 뇌전증(drug-resistant epilepsy)** 환자임.

**반응형 신경자극(responsive neurostimulation)** 장치는 이러한 환자들에게 효과적인 치료효과를 제공하며, 이는 피드백 자극(closed-loop control)을 통한 뇌전증 발작(seizure; 간질 발작) 억제에 기반함.

이 장치는 대뇌피질전극(cortical strip electrode)으로 발작시작영역(seizure-onset zone)의 뇌파(ECoG)를 기록하고 시상(thalamus)에 위치한 뇌심부자극(deep brain stimulation, DBS)에 피드백을 제공하여 효과적인 발작 억제를 가능하게 하는 **폐루프 신경조절술(closed-loop neuromodulation)**을 운용함. 

구체적으로, 뇌파에 발작의 전조 증상인 크고 반복적인 방전 신호가 나타나면, 발작이 진행되기 전에 자극으로 신경 활동을 정상으로 되돌리도록 제어법칙(control law)에 의해 DBS가 제어됨. closed-loop로 제어된 DBS는 시상–피질 경로(thalamocortical pathway)를 통해 발작 시작 영역에 들어가는 구심성 입력을 조절해 발작을 억제함.

![머리와 가슴의 측면 단면. 발작 시작 영역 위 피질 표면에 strip 전극이 놓이고, burr hole을 지난 DBS 리드가 시상에 닿으며, 두 리드가 연장선으로 가슴의 신경자극기에 연결된 폐루프. 발작 유발 입력과 측정 잡음은 별도 화살표로 표시](handout_figures/neuromod_overview.png)

**그림 1.** 반응형 신경자극의 폐루프 구조. 피질 전극으로 측정한 신호 $y_m(t)$를 보고 자극 전류 $u(t)$를 계산하여 DBS로 시상을 자극함. 발작 유발 신호 $w(t)$는 측정하거나 예측할 수 없으며, 뇌파 측정에는 노이즈 $v(t)$가 섞임.

### 문제 시나리오

당신은 미국 미네소타에 위치한 세계 최대 의료기기 및 헬스케어 클러스터 메디컬 앨리(Medical Alley)에 근무하는 biomedical engineer로 차세대 모델용 제어기 설계를 맡아, 회사 제휴 병원을 통해 이전 모델을 이식한 환자의 자극-뇌파 반응 실험 데이터(주파수 응답)를 얻음.

그러나, 다음과 같은 문제들이 존재함.

- 뇌파를 출력하는 뇌 조직 내부 신경상태(neural state)의 dynamical system을 알지 못함.
- 신경상태는 직접 측정할 수 없어 뇌파에서 추측해야 함.
- 발작을 일으키는 신호 $w(t)$는 예측할 수 없는 입력으로 신경상태에 입력됨.
- 뇌파 측정에는 센서 노이즈 $v(t)$가 존재함.
- 자극 전류 $u(t)$는 안전상의 이유로 40 mA를 넘을 수 없음.

문제를 해결하고 제어기를 설계하기 위해, 주파수응답 데이터로 전달함수와 state-space model을 규명하고 LQR 기법과 full-order estimator에 기반한 제어기를 설계하기로 결정함.

## 2. Problem Condition & Data

문제 해결에 필요한 상수 조건들은 `starter_code/project_config.m`를 참고하라.

(*모든 시계열 데이터에는 `t` [s], `u` [mA], `y` [mV], `sample_time` (0.005 s), `measurement_noise_std` [mV]가 들어 있음)

데이터 정보는 아래 표를 참고하라.


| 파일 (`starter_code/data/`) | 내용                                                                                                                             | 용도                 |
| ------------------------- | ------------------------------------------------------------------------------------------------------------------------------ | ------------------ |
| `id_frf.mat`              | 작은 정현파 자극(`input_amplitude` = 0.5)에 대한 정상상태 진폭비 `mag_ratio`와 위상 `phase_deg` \[deg\]. 0.5–40 Hz 사이 24개 각주파수 `w_rad_s` \[rad/s\] | 전달함수 추정            |
| `id_time.mat`             | 작은 다중 정현파(multi-sine) 자극에 대한 12 s 기록                                                                                           | 참고용 (식별 실험의 시간 기록) |
| `validation_time.mat`     | 계단 입력과 정현파 버스트(burst)를 넣은 별도 실험의 10 s 기록                                                                                       | 검증 전용              |
| `openloop_event.mat`      | 장치를 끈 상태($u = 0$)의 9 s 기록. 2–5 s에 발작 유발 입력이 들어옴 (그림 2)                                                                         | 개루프 기준             |
| `problem_spec.mat`        | 구조체 `spec`: 자극 한계, 사건 시각, 회복 대역과 유지 시간, 성능 목표                                                                                  | 요구사항 값             |


![장치를 끈 상태의 측정 신호. 2초부터 5초까지 음영 구간에서 약 10 mV 크기의 반복성 방전이 나타나고 그 밖에서는 0 mV 부근에 머무름](handout_figures/openloop_event.png)

**그림 2.** 공개 발작 기록(`openloop_event.mat`). (2–5 s)에 발작 유발 입력이 들어오면 측정 신호가 기저선에서 크고 반복적인 방전으로 바뀜.

---

## 3. Problems (95 + 5점)

### Task 1-7을 수행하고 보고서를 작성하라.

- MATLAB 명령 창에서 `task2_identification.main()`와 같이 각 Task 검증 값을 확인 가능함.
- 각 함수의 인자(argument)와 입출력(input/output) 형식은 함수 도움말(help)을 참고 바람.
- 공통 상수와 시험 조건은 `project_config.m`에 정의되어 있으며 별도 수정/구현이 필요없음.
- Task 3–7은 Task 2에서 설계한 dynamical system에 기반함 (앞 Task의 함수를 불러 사용). 따라서, Task 순서대로 구현을 권고함.


| Task         | 구현 파일                    | 구현할 함수                                                                            |
| ------------ | ------------------------ | --------------------------------------------------------------------------------- |
| Task 1       | (보고서만)                   | —                                                                                 |
| Task 2       | `task2_identification.m` | `build_candidate_tf`, `evaluate_frf`, `validate_time`                             |
| Task 3       | `task3_structure.m`      | `realize_state_space`, `compute_modes`, `compute_ctrb_obsv`, `sweep_cancellation` |
| Task 4       | `task4_lqr.m`            | `design_lqr`, `simulate_state_feedback`, `sweep_rho`                              |
| Task 5       | `task5_estimator.m`      | `scale_observer_poles`, `design_estimator`, `simulate_estimation_error`           |
| Task 6       | `task6_closed_loop.m`    | `build_augmented_matrix`, `simulate_output_feedback`                              |
| Task 7       | `task7_testbed.m`        | `check_submission`                                                                |
| Task 2, 4, 5 | `my_design_choices.m`    | 후보 극점/영점/이득, 선택 차수, $\rho$ 후보와 선택값, 추정기 배수                                        |


---

### Task 1 — 문제 정의 (8점)

SSM의 기본 구조는 아래와 같다 ($y$는 노이즈 없는 출력이고, $y_m$는 실제 센서가 측정한 출력)

$$
\dot{x}(t) = Ax(t) + Bu(t) + B_w w(t), \qquad y(t) = Cx(t), \qquad y_m(t) = y(t) + v(t)
$$

피드백 입력 $u = -Kx$를 적용하면 폐루프 극점은 다음 특성방정식(characteristic equation)의 근이며, 이 근이 모두 좌반면(left half-plane)에 있어야 폐루프가 안정함.

$$
\det\left[sI - (A - BK)\right] = 0
$$

**TO-DO:**

(a) $u$, $w$, $y$, $y_m$, $v$, $x$가 문제 상황에서 각각 무엇을 나타내는지 설명하라.

(b) 이 장치의 최종 목적이 4대 제어 목표 중 무엇에 해당하는지 고르고, 그 이유를 설명하라  
(4대 제어 목표: 안정성(stability), 조절(regulation), 추종(tracking), 외란 제거(disturbance rejection)/민감도(sensitivity)).

---

### Task 2 — 전달함수와 SSM 구성 (22점)

구현 파일: `task2_identification.m`, `my_design_choices.m`

(*본 task에서 선택한 전달함수를 Task 3(a)에서 상태공간 모델 $(A, B, C, D)$로 바꾸어 Task 3–7에 사용함)

#### 사전지식: Bode plot과 transfer function

전달함수는 극점 $p_j$, 영점 $z_i$, 저주파 이득 $g$로 정하며 ($k$는 $G(0) = g$를 만족하도록 조정)

$$
G(s) = k\,\frac{\prod_i (s - z_i)}{\prod_j (s - p_j)}, \qquad G(0) = g
$$

- **2차 모델:** 가장 낮은 주파수에서 나타나는 꺾임을 복소 극점 쌍 하나로 설명 (영점 두지 않음).
- **4차 모델:** 2차 후보에 더 높은 주파수의 꺾임을 설명하는 복소 극점 쌍 하나를 더함 (영점 두지 않음).
- **6차 모델:** 4차 후보에 실수 극점 2개와 극점만으로 설명되지 않는 진폭 기울기와 위상 변화를 실수 영점(최대 4개)으로 맞춤.

전달함수 모델의 정확도는 다음 두 지표로 측정.

$$
e = \frac{\lVert \hat{H} - H \rVert}{\lVert H \rVert}, \qquad
\text{fit} = 100\left(1 - \frac{\lVert y - \hat{y} \rVert}{\lVert y - \bar{y} \rVert}\right)\ [\%]
$$

- $H$는 24개 주파수에서 측정한 복소 주파수응답 - 크기: `mag_ratio` 위상:`phase_deg`
- $\hat{H}$는 설계한 전달함수 모델의 주파수응답
- $y$와 $\hat{y}$는 시계열 기록과 모델 예측, $\bar{y}$는 기록의 평균

※ $e$가 작고 fit이 클수록 좋음. 차수를 올려도 $e$가 크게 줄지 않으면 낮은 차수를 택함.

**TO-DO:**

(a) `id_frf.mat`의 크기(`mag_ratio`)와 위상(`phase_deg`)으로 로그 주파수축 Bode plot을 그려라.

(b) Bode plot을 근거로 2,4,6차 모델의 $p_j$, $z_i$, $g$ 를 정하여 `my_design_choices.m`의 `candidates`에 입력하라. $p_j$, $z_i$, $g$로 전달함수를 만드는 함수 `build_candidate_tf`를 구현하여 세 모델의 전달함수를 구하라. 각 극점과 영점이 Bode plot의 어떤 특징(진폭 기울기, 꺾임 주파수, 공진, 위상 변화)에 근거했는지 설명하라.

(c) `evaluate_frf`를 구현하여 후보 전달함수의 주파수응답을 측정값과 비교하여 진폭비, 위상, 오차 $e$를 계산하라. 세 모델의 $e$를 비교하여 최종 전달함수 모델을 고르고 이유를 설명하라. 최종 모델의 차수를 `my_design_choices.m`의 `selected_order`에 입력하라.

(d) `validate_time`을 구현하여 `validation_time.mat`의 시계열 입출력(`t`: 시간축, `u`: 입력신호, `y`: 출력신호)에 대한 최종 모델의 fit을 계산하고 80% 이상인지 확인하라.

---

### Task 3 — Controllability와 Observability (15점)

구현 파일: `task3_structure.m`

Task 2에서 선택한 모델의 controllability, observability를 판정하라 (이 모델은 SISO 이므로 controllability matrix $\mathcal{C}$와 observability matrix $\mathcal{O}$는 $n \times n$ 정사각 행렬이며, determinant가 0이 아니면 각각 controllable, observable임)

$$
\mathcal{C} = \begin{bmatrix} B & AB & \cdots & A^{n-1}B \end{bmatrix}, \qquad
\mathcal{O} = \begin{bmatrix} C \\ CA \\ \vdots \\ CA^{n-1} \end{bmatrix}
$$

**TO-DO:**

(a) `realize_state_space`를 구현하여 Task 2에서 선택한 전달함수를 부분분수 전개(partial fraction expansion)로 모달 형식(modal canonical form) SSM $(A, B, C, D)$로 변환하라. (실수 극점은 $1 \times 1$ 블록, 복소 켤레 극점 쌍 $\sigma \pm j\omega$는 $2 \times 2$ 블록 $[\sigma,\ -\omega;\ \omega,\ \sigma]$로 둠; hint: `residue`) 

(b) `compute_modes`를 구현하여 SSM의 개루프 극점과 영점을 구하라 (아래 수식 이용). 

$$
\det(sI - A) = 0 \qquad \det\begin{bmatrix} sI - A & -B \\ C & D \end{bmatrix} = 0
$$

- Task2 전달함수와 같은지 확인하라.
- 극점과 영점을 복소평면에 함께 그리고 개루프 모델이 안정한지 판단하라.
- 서로 가장 가까운 극점–영점 쌍과 그 간격 $\lvert p - z\rvert / \lvert p\rvert$를 계산하여 보고하라.

(c) `compute_ctrb_obsv`를 구현하여 $\mathcal{C}$와 $\mathcal{O}$를 만들고 $\det\mathcal{C}$, $\det\mathcal{O}$를 계산하라. 이 값으로 모델이 controllable하고 observable한지 판정하라.

(d) `sweep_cancellation`을 구현하여 near pole–zero cancellation이 $K$와 $L$에 주는 영향을 시험하라. (b)에서 찾은 영점을 그 극점 쪽으로 옮겨 상대 간격을 `cancellation_gaps`(0.2~0.001)로 줄이면서, 간격마다 다음을 수행하라.

- (a)의 modal form $(A, B, C)$에서 $\det\mathcal{C}$, $\det\mathcal{O}$를 구하라. 또 $\det[sI - (A - BK)] = 0$과 $\det[sI - (A - LC)] = 0$의 근이 각각 개루프 극점의 실수부만 1.2배 한 값이 되도록 $K$와 $L$을 구하라.
- 전치 SSM $(A^{\mathsf T}, C^{\mathsf T}, B^{\mathsf T})$에 대해서도 $\det\mathcal{C}$, $\det\mathcal{O}$, $K$, $L$을 구하라. (두 SSM의 전달함수는 같음)
- 두 SSM의 $\lVert K\rVert$, $\lVert L\rVert$, $\lvert\det\mathcal{C}\rvert$, $\lvert\det\mathcal{O}\rvert$를 간격에 대한 로그 축 그래프로 그리고, $\lVert K\rVert$, $\lVert L\rVert$의 변화를 $\lvert\det\mathcal{C}\rvert$, $\lvert\det\mathcal{O}\rvert$와 연결해 설명하라.

(e) (d)의 결과를 이용해 $\det\mathcal{C} = 0$이면 arbitrary pole placement가, $\det\mathcal{O} = 0$이면 full-state estimator 설계(추정기 극점의 임의 배치)가 불가능한 이유를 설명하라.

---

### Task 4 — LQR 설계 (18점)

구현 파일: `task4_lqr.m`, `my_design_choices.m`

필요 이상의 자극을 쓰지 않으면서 출력 편차를 줄이는 상태 피드백 이득 $K$를 설계함.

#### 사전지식: 출력 편차 에너지와 자극 에너지

출력 편차 에너지와 자극 에너지를 다음과 같이 정의함.

$$
E_y = \int y^2(t)\,dt, \qquad E_u = \int u^2(t)\,dt
$$

LQR은 두 에너지의 가중합을 최소화하는 $K$를 구함. $\rho$가 클수록 출력 편차를, 작을수록 자극을 더 무겁게 봄.

$$
J = \int_0^\infty \left(\rho\, y^2(t) + u^2(t)\right) dt, \qquad Q = \rho\, C^{\mathsf T} C, \quad R = 1, \qquad 1 \le \rho \le 10^4
$$

이 비용을 최소화하는 폐루프 극점은 다음 SRL(symmetric root locus) 방정식의 좌반면 근임.

$$
1 + \rho\, G(-s)G(s) = 1 + \rho\,\frac{N(-s)N(s)}{D(-s)D(s)} = 0, \qquad G(s) = C(sI - A)^{-1}B = \frac{N(s)}{D(s)}
$$

#### 신호 조건과 설계 요구사항


| 항목          | 조건                                                               |
| :-----------: | ---------------------------------------------------------------- |
| 자극 전류 $u$   | 부호가 있는 스칼라, 단위 mA. 항상 $\lvert u(t)\rvert \le 40\ \text{mA}$ (필수) |
| 측정 신호 $y_m$ | 단위 mV. 발작 전 평균을 제거하여 조용한 피질에서 0 mV 부근이며, 측정 잡음 $v$가 섞여 있음        |
| 시간          | 데이터는 5 ms 간격으로 기록됨. 제어기는 연속시간(continuous-time)으로 설계함             |
| 안정성         | 폐루프 극점, 즉 $\det[sI - (A - BK)] = 0$의 근이 모두 좌반면에 있음 (필수)          |
| 출력 편차       | $E_y$의 폐루프/개루프 비 0.45 이하 (설계 단계에서는 (c)의 시험 외란 펄스로 확인) |
| 포화          | 발작 사건 시작 후 기록 시점 중 자극 전류가 한계(40 mA)에 도달한 비율 5% 이하                |
| 회복          | 발작 사건 종료 후 뇌파가 기저선 $\pm 0.12$ mV 안에 0.5 s 동안 머무름                 |


**TO-DO:**

(a) $1 \le \rho \le 10^4$ 범위에서 로그 간격으로 $\rho$를 5개 이상 골라 `my_design_choices.m`의 `rho_grid`에 입력하라. 주어진 $\rho$에 대해 LQR 이득 $K$와 폐루프 극점을 계산하는 `design_lqr`를 구현하여 각 $\rho$의 $K$를 구하라.

(b) (a)의 각 $\rho$에 대해 `design_lqr`가 돌려준 폐루프 극점, 즉 $\det[sI - (A - BK)] = 0$의 근을 복소평면에 함께 그려라. $\rho$가 커질 때 극점이 어떻게 움직이는지 보이고, $\rho \to 0$과 $\rho \to \infty$에서 극점이 어디로 가는지를 SRL 방정식으로 설명하라. (hint: `rlocus`)

(c) 모델 입력 채널에 더한 시험 외란 펄스(`project_config.m`의 `lqr_test`)에 대한 응답과 $E_y$, $E_u$를 계산하는 `simulate_state_feedback`을 구현하라. 이 함수를 $\rho$마다 호출하여 출력 편차 에너지 비 $E_y / E_y^{\text{OL}}$, 자극 에너지 $E_u$, 40 mA 한계 대비 최대 $\lvert u\rvert$를 표로 정리하는 `sweep_rho`를 구현해 결과를 분석하라. ($E_y^{\text{OL}}$: $K = 0$일 때의 출력 편차 에너지) 

(d) 설계 요구사항을 기준으로 $\rho$, $K$를 선택하고 근거를 보고하라. 선택된 $\rho$를  `my_design_choices.m`의 `rho`에 입력하라.

---

### Task 5 — Full-state estimator 설계 (15점)

구현 파일: `task5_estimator.m`, `my_design_choices.m`

측정할 수 있는 신호는 $y_m$뿐이므로, 피드백 법칙에 필요한 상태를 estimator로 복원함.

#### 사전지식: 분리 원리(separation principle)

상태 대신 추정값으로 제어하면($u = -K\hat{x}$), 추정 오차 $\tilde{x} = x - \hat{x}$에 대해 다음이 성립함.

$$
\dot{x} = (A - BK)x + BK\tilde{x}, \qquad \dot{\tilde{x}} = (A - LC)\tilde{x}
$$

따라서 폐루프 극점은 $\det[sI - (A - BK)] = 0$의 근과 $\det[sI - (A - LC)] = 0$의 근을 합친 것이며, $K$와 $L$을 따로 설계할 수 있음. 추정 오차가 Task 4에서 설계한 응답을 흐리지 않도록 추정기 극점을 제어기 극점보다 빠르게 둠.

**TO-DO:**

(a) Task 4(d)에서 선택한 $\rho$의 제어기 극점 $p_c$, 즉 $\det[sI - (A - BK)] = 0$의 근의 실수부에만 배수를 곱하고 허수부는 유지하여 추정기 목표 극점을 만드는 `scale_observer_poles`를 구현하라. 배수 2, 4, 6에 대한 목표 극점 후보를 구하라.

(b) `design_estimator`를 구현하여 Ackermann 공식으로 estimator의 극점, 즉 $\det[sI - (A - LC)] = 0$의 근이 (a)의 목표 극점이 되도록 하는 $L$을 구하라. 실제로 배치된 극점과 목표 극점의 상대 오차를 계산하고, 오차가 $10^{-10}$ 이상인 후보는 제외하라.

(c) 초기 추정 오차의 수렴과 측정 잡음 $v(t)$의 영향을 계산하는 `simulate_estimation_error`를 구현하라. 오차 동역학

$$
\dot{\tilde{x}} = (A - LC)\tilde{x} + B_w w - Lv
$$

을 이용하여 (b)에서 남은 후보마다 다음 두 가지를 비교하라.

- 잡음이 없을 때 초기 추정 오차가 사라지는 속도
- $-Lv$ 항을 통해 측정 잡음이 추정 오차와 자극 전류에 미치는 영향

이 비교에 근거해 추정기 목표 극점의 배수(2, 4, 6 중 하나)를 선택하여 `my_design_choices.m`의 `observer_factor`에 입력하고 선택 근거를 제시하라.

---

### Task 6 — 제어기와 추정기의 결합 및 폐루프 검증 (10점)

구현 파일: `task6_closed_loop.m`

Task 4의 상태 피드백과 Task 5의 추정기를 결합하여 출력 피드백 제어기를 구성하고, SSM에서 안정성과 응답을 확인함.

#### 사전지식: 출력 피드백 제어기의 구조

제어기는 다음과 같이 구현함.

$$
\dot{\hat{x}} = A\hat{x} + Bu_{\text{actual}} + L\left(y_m - C\hat{x}\right), \qquad u = -K\hat{x}, \qquad u_{\text{actual}} = \mathrm{sat}_{40}(u)
$$

추정기에는 요청 명령 $u$가 아니라 장치가 실제로 전달한 명령 $u_{\text{actual}}$을 넣음. 그렇지 않으면 명령이 포화될 때마다 추정값이 실제 상태에서 벗어남.

![플랜트, 측정 잡음 합산점, 추정기, 상태 피드백 이득, 포화 블록으로 이루어진 출력 피드백 블록선도. 포화 출력이 플랜트와 추정기로 분기됨](handout_figures/closed_loop_block_diagram.png)

**그림 3.** 출력 피드백 제어기의 블록선도. 점선 상자 안의 추정기와 상태 피드백 이득이 제어기이며, 포화를 거친 명령 $u_{\text{actual}}$이 플랜트와 추정기에 함께 들어감.

포화가 없을 때 상태 $x$와 추정 오차 $\tilde{x} = x - \hat{x}$로 쓴 폐루프 시스템 행렬은 다음과 같음.

$$
A_{\text{aug}} = \begin{bmatrix} A - BK & BK \\ 0 & A - LC \end{bmatrix}
$$

**TO-DO:**

(a) 결합 시스템 행렬 $A_{\text{aug}}$의 극점을 구하고 제어기 극점과 추정기 극점의 합집합과 비교하는 `build_augmented_matrix`를 구현하라. $\det(sI - A_{\text{aug}}) = 0$의 근이 $\det[sI - (A - BK)] = 0$의 근과 $\det[sI - (A - LC)] = 0$의 근을 합친 것과 같고, 모두 열린 좌반면(open left half-plane)에 있는지 수치로 확인하라.

(b) SSM에 추정기와 포화를 포함한 폐루프의 시간 응답을 계산하는 `simulate_output_feedback`을 구현하여 `project_config.m`의 네 가지 상황에서 응답을 구하라: 초기 상태와 추정값이 다를 때의 회복, 외란 응답, 전극 잡음 응답, 명령이 포화될 때의 거동. 포화 상황에서 명령이 포화되지 않으면 외란 크기를 키워 다시 계산하라.

---

### Task 7 — 환자 이식 준비 (7점)

구현 파일: `task7_testbed.m`

당신의 기여로 차세대 closed-loop neuromodulation 디바이스가 완성되었고, 이 소식은 수술을 받을 예정인 환자에게 전달됨. 환자는 당신에게 더욱 고도화된 기기로 병의 상태가 호전되길 무척 기대한다는 감사 인사를 전함.

이제 디바이스와 함께 병원에 보낼 tech report에 포함될 제어기 스펙시트를 작성하라.

**TO-DO:**

모델 크기, $D = 0$, LQR 이득 일치, 추정기 극점 일치, 폐루프 안정성 등 이식 전 조건을 점검하는 `check_submission`을 구현하라. `task7_testbed.main()`을 실행하여 모든 조건을 통과한 제어기를 `controller_submission.mat`에 저장하고, 출력되는 제어기 스펙 시트를 보고서에 첨부하라.

### Task $\Omega$

당신이 개발한 의료기기가 환자를 구하고, 부작용으로 환자의 생명을 위험에 빠뜨리지 않도록 기도하라

### * 보고서 및 코드 재현성 (5점)

완성한 `task2~7` 파일과 `my_design_choices.m`만으로 보고서의 모든 수치와 그림을 다시 만들 수 있어야 함.

---

## 4. Starter Code & Submission


| 파일                                                         | 내용                                                      | 제출     |
| ---------------------------------------------------------- | ------------------------------------------------------- | ------ |
| `starter_code/project_config.m`                            | 공통 상수, 설계 요구사항, Task 4–6 시험 조건 (수정 금지)                  | 제출 안 함 |
| `starter_code/write_submission.m`                          | 제출 파일 저장 함수 (수정 금지)                                     | 제출 안 함 |
| `starter_code/data/`                                       | 2절의 데이터                                                 | 제출 안 함 |
| `starter_code/my_design_choices.m`                         | 설계 결정 (TODO 블록)                                         | **필수** |
| `starter_code/task2_identification.m` \~ `task7_testbed.m` | Task 2–7 함수 (TODO 블록)                                   | **필수** |
| `starter_code/run_tasks_starter.m`                         | Task 2–7 함수를 불러 검증 값을 출력하고 보고서용 그림을 그리는 절(section) 스크립트 | 선택     |
| `controller_submission.mat`                                | Task 7에서 생성되는 제어기 파일                                    | **필수** |
| **최종 보고서 (PDF)**                                           | Task 1–7의 설명, 수치표, 그림                                   | **필수** |


**환경 점검:** MATLAB과 Control System Toolbox가 필요함(R2025b에서 검증함). `starter_code/` 폴더에서 `cfg = project_config(); f = load(fullfile(cfg.data_dir, 'id_frf.mat')); numel(f.w_rad_s)`를 실행하라. 정상이면 `24`가 출력됨.

**사용할 수 있는 방법:** 기본 행렬 연산과 `eig`, `roots`, `det`, `rank`, `tf`, `zpk`, `ss`, `tf2ss`, `ss2tf`, `residue`, `pole`, `zero`, `tzero`, `dcgain`, `ctrb`, `obsv`, `bode`, `freqresp`, `margin`, `nyquist`, `rlocus`, `lsim`, `step`, `impulse`, `acker`, `place`, `lqr`, 그림 함수. 다음 방법은 이 과목의 범위를 벗어나므로 설계에 사용할 수 없음: `ssest`, `n4sid`, `tfest`, ARX/OE/PEM, Kalman/LQE/LQG, EKF/UKF, MPC, $H_\infty$ 제어, 적응·비선형 제어, 신경망, 상태 적분 확대(integral augmentation). 소스 코드를 검토하며, 이 방법으로 만든 설계는 이식 후 성능이 좋아도 점수를 받지 못함.

**제어기 파일 형식:** `controller_submission.mat`에는 double 배열 `version, A, B, C, D, K, L, xhat0, rho, observer_poles, idA, idB, idC, idD`만 들어감. `idA`–`idD`는 Task 2에서 선택한 전달함수를 Task 3(a)에서 바꾼 SSM이고, `A`–`D`는 제어기 설계에 사용한 모델로 `idA`–`idD`와 같아야 함(입출력 특성이 같은 상태 좌표 변환은 허용). `A`–`D`의 전달함수가 `idA`–`idD`와 다르면 Task 3–7의 자동 점수를 받을 수 없음. 두 모델 모두 연속시간 [s], 6차 이하, 엄밀히 고유(`D = idD = 0`)해야 함. 이 파일의 수치는 자동으로 확인하며, 확인 과정에서 제출 코드를 실행하지 않음. 보고서와 코드는 담당교수가 검토함.

**제출:** 모든 Task를 한 번에 제출함. 보고서(PDF), 완성한 `my_design_choices.m`과 `task2~7` 파일(스크립트를 사용했다면 `run_tasks_starter.m` 포함), `controller_submission.mat`, 그림 파일을 `StudentID_Name_CSD_TermProject.zip`으로 묶어 제출하라.