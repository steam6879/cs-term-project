classdef task2_identification
    %TASK2_IDENTIFICATION Task 2 — 전달함수 모델 설계와 검증.
    %
    %   아래의 `% === TODO [Task 2(x)] ===` 블록을 모두 구현하고
    %   my_design_choices.m의 TODO [Task 2(b)], [Task 2(c)]를 채운 뒤 명령 창에서
    %
    %       task2_identification.main()
    %
    %   을 실행하면 Task 2 검증 값이 출력됨. 각 함수의 사용법은
    %   `help task2_identification.<함수 이름>`으로 확인함.

    methods (Static)
        function G = build_candidate_tf(poles, zrs, dc_gain)
            %BUILD_CANDIDATE_TF 극점·영점·저주파 이득으로 후보 전달함수를 만듦.
            %
            %   인자(Parameters)
            %   ----------------
            %   poles : double 열벡터 (n×1), 복소수 가능
            %       후보 극점 [rad/s]. 복소 극점은 켤레 쌍을 모두 넣음.
            %   zrs : double 열벡터 (m×1), m < n
            %       후보 영점 [rad/s]. 영점이 없으면 [].
            %   dc_gain : double
            %       저주파 이득 G(0) [mV/mA].
            %
            %   반환값(Returns)
            %   ---------------
            %   G : tf
            %       G(0) = dc_gain이 되도록 이득을 맞춘 엄밀히 고유한(strictly proper)
            %       연속시간 전달함수.

            % === TODO [Task 2(b)] ===
            % 힌트: `zpk`, `dcgain`, `tf`
            error('TODO:Task2b', 'TODO [Task 2(b)]: build_candidate_tf()를 구현하십시오.');
        end

        function out = evaluate_frf(G, frf)
            %EVALUATE_FRF 후보 전달함수의 주파수응답을 측정 FRF와 비교함.
            %
            %   인자(Parameters)
            %   ----------------
            %   G : tf
            %       비교할 후보 전달함수 (build_candidate_tf의 반환값).
            %   frf : struct
            %       id_frf.mat의 내용 (w_rad_s, mag_ratio, phase_deg).
            %
            %   반환값(Returns)
            %   ---------------
            %   out : struct
            %       mag_ratio  모델의 진폭비, frf.w_rad_s와 같은 크기.
            %       phase_deg  모델의 위상 [deg], 연속이 되도록 펼친(unwrap) 값.
            %       rel_error  복소 주파수응답 상대오차
            %                  norm(H_model - H_measured) / norm(H_measured).

            % === TODO [Task 2(c)] ===
            % 힌트: `freqresp`, `squeeze`
            error('TODO:Task2c', 'TODO [Task 2(c)]: evaluate_frf()를 구현하십시오.');
        end

        function out = validate_time(G, rec)
            %VALIDATE_TIME 시계열 기록에 대한 전달함수 모델의 예측과 적합도를 계산함.
            %
            %   인자(Parameters)
            %   ----------------
            %   G : tf
            %       검증할 전달함수 (초기 조건 0).
            %   rec : struct
            %       validation_time.mat (또는 id_time.mat)의 내용 (t, u, y).
            %
            %   반환값(Returns)
            %   ---------------
            %   out : struct
            %       y_pred       모델 예측 출력 [mV], rec.t와 같은 크기.
            %       fit_percent  적합도 100*(1 - norm(y - y_pred)/norm(y - mean(y))) [%].

            % === TODO [Task 2(d)] ===
            % 힌트: `lsim`
            error('TODO:Task2d', 'TODO [Task 2(d)]: validate_time()를 구현하십시오.');
        end

        function [G_sel, Gs] = candidate_tfs(choices)
            %CANDIDATE_TFS (제공) 설계 결정의 후보들을 전달함수로 만들고 선택 후보를 반환함.
            %
            %   인자(Parameters)
            %   ----------------
            %   choices : struct
            %       my_design_choices()의 반환값.
            %
            %   반환값(Returns)
            %   ---------------
            %   G_sel : tf
            %       choices.selected_order 차수의 후보 전달함수. selected_order가 비어
            %       있으면 [].
            %   Gs : cell (1×3)
            %       모든 후보의 전달함수.
            assert(~isempty(choices.candidates) && ~isempty(choices.candidates(1).poles), ...
                'Task2:Choices', 'my_design_choices.m의 TODO [Task 2(b)]를 채우십시오.');
            Gs = cell(1, numel(choices.candidates));
            orders = zeros(1, numel(choices.candidates));
            for k = 1:numel(choices.candidates)
                c = choices.candidates(k);
                Gs{k} = task2_identification.build_candidate_tf(c.poles, c.zeros, c.dc_gain);
                orders(k) = numel(c.poles);
            end
            G_sel = [];
            if isfinite(choices.selected_order)
                j = find(orders == choices.selected_order, 1);
                assert(~isempty(j), 'Task2:Choices', 'selected_order에 해당하는 후보가 없음.');
                G_sel = Gs{j};
            end
        end

        function main()
            %MAIN Task 2 검증 값을 출력함.
            % --- Task 2(a): 측정 주파수응답 불러오기
            cfg = project_config();
            frf = load(fullfile(cfg.data_dir, 'id_frf.mat'));
            rec_val = load(fullfile(cfg.data_dir, 'validation_time.mat'));
            fprintf('[Task 2(a)] FRF 측정점 %d개, %.2f ~ %.2f Hz, 입력 진폭 %.2f\n', ...
                numel(frf.w_rad_s), frf.w_rad_s(1)/(2*pi), frf.w_rad_s(end)/(2*pi), frf.input_amplitude);
            choices = my_design_choices();

            % --- Task 2(b): 후보 전달함수
            [G_sel, Gs] = task2_identification.candidate_tfs(choices);
            for k = 1:numel(Gs)
                fprintf('[Task 2(b)] %-8s 차수 %d, 저주파 이득 %.4f mV/mA\n', ...
                    choices.candidates(k).name, order(Gs{k}), dcgain(Gs{k}));
            end

            % --- Task 2(c): 측정 FRF와 비교, 차수 선택
            fprintf('[Task 2(c)] %-8s %6s %16s\n', 'name', 'order', 'FRF rel. error');
            for k = 1:numel(Gs)
                e = task2_identification.evaluate_frf(Gs{k}, frf);
                fprintf('[Task 2(c)] %-8s %6d %16.4f\n', choices.candidates(k).name, ...
                    order(Gs{k}), e.rel_error);
            end
            assert(~isempty(G_sel), 'Task2:Choices', ...
                'my_design_choices.m의 TODO [Task 2(c)]를 채우십시오.');
            fprintf('[Task 2(c)] 선택 차수 %d\n', choices.selected_order);

            % --- Task 2(d): 선택 모델의 시간 영역 검증
            fv = task2_identification.validate_time(G_sel, rec_val);
            fprintf('[Task 2(d)] fit(validation_time) %.2f %%\n', fv.fit_percent);
        end
    end
end
