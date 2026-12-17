# RV32I CPU UVM Verification

**RV32I CPU R-Type / I-Type 기능 검증 · SystemVerilog / UVM**

32비트 RV32I Multi-Cycle CPU의 산술·논리·비교·시프트 명령어 **19종**을 검증한 프로젝트입니다. 기존 랜덤 검증을 독립적으로 재현하고, x0 및 경계값 Directed Test와 Mutation Test로 검증 환경을 보완했습니다.

`RV32I` · `SystemVerilog` · `UVM 1.2` · `Synopsys VCS` · `Verdi`

**프로젝트 유형:** 4인 팀 프로젝트 (발표자료 2026.09.16) · **개인 담당:** R-Type / I-Type UVM 검증  
**독립 재검증 및 보완:** 2026.12.16

[개인 기여도](#1-contribution) · [검증 구조](#3-verification-architecture) · [검증 결과](#5-verification--results) · [대표 파형](#6-waveform-analysis) · [실행 가이드](docs/build.md)

| Constrained Random | Functional Coverage | Directed Tests | Mutation Detection |
| :---: | :---: | :---: | :---: |
| **200,000/200,000** PASS | **100%** | **40/40** PASS | **2/2** 검출 |
| 19종 명령어 | 기존 정의 항목 기준 | x0 6 + 경계값 34 | 선정 오류 2종 기준 |

**핵심 설계 판단:** AI 지원으로 x0 실제 읽기 경로와 고정 예상값 Checker를 보완하고 선정 Mutation 2종의 검출 능력을 확인.

**핵심 코드:** [x0 Checker](enhanced/tb/rv32i_x0_test.svh) · [Boundary Checker](enhanced/tb/rv32i_boundary_test.svh) · [Mutation 생성](scripts/prepare_mutation.py)

**Notion:** [프로젝트 상세 및 PDF](https://slender-abacus-67e.notion.site/4385d7e0a4f0818fbb09cd7f6316c8f2) · [전체 포트폴리오](https://slender-abacus-67e.notion.site/Engineering-Portfolio-4315d7e0a4f0806fae59e16c27ac04a9)  
**검증 자료:** [상세 기록](docs/verification.md) · [빌드 가이드](docs/build.md)

## 1. Contribution

| 구분 | 담당 및 수행 내용 |
| --- | --- |
| 개인 담당 | R-Type / I-Type UVM 검증 |
| 독립 재현 | 별도 작업 환경에서 원본 RTL·UVM 재컴파일 및 200,000회 검증 |
| 검증 보완 | AI 지원을 활용한 x0·Boundary Sequence / Checker 추가 및 적용 |
| 검출 능력 | 정상 RTL을 보존하고 별도 복사본에 두 가지 오류 주입 |
| 증빙 | VCS 실행, Verdi 분석, 로그 보존 및 결과 대조 |

CPU/APB RTL은 팀 공동 산출물입니다. 전체 CPU를 단독 설계하거나 팀 발표를 직접 수행한 것으로 주장하지 않습니다. [소스 출처 및 변경 구분](docs/source-review.md)

## 2. Development Environment

| 항목 | 사양 |
| --- | --- |
| DUT | RV32I Multi-Cycle CPU (`rv32i_cpu`) |
| 검증 언어 | SystemVerilog / UVM 1.2 |
| Simulator | Synopsys VCS W-2024.09-SP1 |
| Waveform | Verdi W-2024.09-SP2 / FSDB |
| Clock / Timescale | 100 MHz / 1 ns · 1 ps |
| 실행 환경 | Linux / Makefile / MobaXterm SSH |

## 3. Verification Architecture

```mermaid
flowchart TD
    subgraph STIM[UVM stimulus path]
        direction LR
        T[Test] --> S[Sequence] --> Q[Sequencer] --> D[Driver]
    end
    D -->|Instruction and check_en| TX[rv32i_if · drive]
    TX -->|Instruction input| CPU[RV32I CPU DUT]
    CPU -->|FSM / ALU / register signals| RX[rv32i_if · observe]
    RX -->|Sample| M[Monitor]
    M --> SC[Scoreboard]
    M --> C[Functional Coverage]
    M --> K[Directed Checker]
```

Driver는 LUI/ADDI로 피연산자를 준비하고 대상 명령어를 입력합니다. Monitor는 EXECUTE 상태의 내부 신호와 다음 상승 에지 이후의 rd 결과를 수집하여 Scoreboard, Coverage 및 Directed Checker로 전달합니다. 구조도의 drive/observe는 동일한 인터페이스의 구동·관측 경로이며, Directed Checker는 추가 테스트에서만 연결됩니다.

| Type | 검증 명령어 |
| --- | --- |
| R-Type (10) | ADD, SUB, SLL, SLT, SLTU, XOR, SRL, SRA, OR, AND |
| I-Type (9) | ADDI, SLLI, SLTI, SLTIU, XORI, SRLI, SRAI, ORI, ANDI |

## 4. Verification Strategy

| 방식 | 검증 내용 |
| --- | --- |
| Constrained Random | 명령어·레지스터 조합 및 Shift/Immediate Coverage |
| x0 Directed | 쓰기 시도 후 실제 두 레지스터 읽기값 확인 |
| Boundary Directed | 32비트 wrap-around, Immediate 경계, Shift 0/31/32, Signed/Unsigned |
| Mutation | SLT signed → unsigned, SRA arithmetic → logical |

> **핵심 개선:** 원본 TB는 rd=x0일 때 `rd_data`를 0으로 처리합니다. 추가 Checker는 실제 `rf_rd1`, `rf_rd2`와 이후 목적 레지스터의 결과를 검사합니다. Boundary Checker는 고정된 예상 명령어 코드와 연산값을 실제 결과와 비교합니다.

## 5. Verification & Results

2026년 12월 16일 VCS 실행 결과입니다.

| Test | PASS | FAIL | UVM W / E / F |
| --- | ---: | ---: | :---: |
| Baseline Random | 200,000 | 0 | 0 / 0 / 0 |
| x0 Directed | 6 | 0 | 0 / 0 / 0 |
| Boundary Directed | 34 | 0 | 0 / 0 / 0 |

**정상 RTL: 200,040/200,040 PASS** · Baseline Functional Coverage 100% (정의된 bin/cross 기준).

| Mutation | 검출 TC | UVM Error / Fatal | 판정 |
| --- | --- | ---: | --- |
| MUT01 — SLT / SLTI | 21, 22, 26 | 12 / 1 | 검출 성공 |
| MUT02 — SRA / SRAI | 12, 18 | 8 / 1 | 검출 성공 |

Mutation의 UVM 오류는 의도적으로 주입한 결함의 검출 결과이며 정상 RTL 검증 실패에 합산하지 않습니다. Baseline의 Sequence·Monitor·Scoreboard 200,000개 명령어 코드도 실행 로그에서 순서대로 대조하여 모두 일치함을 확인했습니다.

[상세 검증 기록](docs/verification.md) · [실행 요약 CSV](results/run-summary.csv) · [Coverage](results/baseline/functional-coverage.csv) · [명령어별 빈도](results/baseline/instruction-counts.csv) · [로그 대조](results/baseline/log-audit.txt)

## 6. Waveform Analysis

### x0 — Write Attempt & Readback

![x0 directed waveform with TC03 and TC04 callouts](docs/waveforms/x0-annotated.svg)

TC03에서 0x23456789를 x0에 쓰려고 시도했으나, TC04에서 두 실제 읽기 경로와 x6 결과가 모두 0임을 확인했습니다. [원본 파형](docs/waveforms/x0.png) · [x0 로그](results/directed/x0-simulation-excerpt.txt)

### SLT vs SLTU — Signed / Unsigned

![Signed unsigned waveform with TC21 and TC23 callouts](docs/waveforms/signed-unsigned-annotated.svg)

동일 피연산자(0x80000000, 0x7FFFFFFF)에 대해 SLT는 1, SLTU는 0을 출력합니다. [원본 파형](docs/waveforms/signed-unsigned.png) · [Boundary 로그](results/directed/boundary-simulation-excerpt.txt)

위 주석은 기존 캡처의 실행 구간을 표시하고 검증 로그의 전체 값을 별도 표기한 것입니다. 실제 파형 데이터는 변경하지 않았습니다.

추가 파형: [ADD](docs/waveforms/add.png) · [SRLI](docs/waveforms/srli.png) · [ADDI](docs/waveforms/addi.png) · [SRAI](docs/waveforms/srai.png)

## 7. Build & Reproduce

[VCS 실행 및 재현 가이드](docs/build.md)

```text
rv32i-cpu-uvm-verification/
├── baseline/    # 원본 RTL / UVM
├── enhanced/    # 동일 RTL + Directed Tests
├── mutation/    # 오류 주입 patch
├── scripts/     # 격리된 mutation 생성 도구
├── results/     # 로그 발췌 / CSV
└── docs/        # 파형 / 실행 / 검증 문서
```

원본 Makefile 및 상대 경로를 유지합니다. VCS/Verdi 라이선스 환경이 필요하며 대용량 원본 로그, FSDB, 빌드 파일은 별도 보관합니다.

## 8. Limitations

- 검증 범위는 19종 R/I-Type 명령어입니다. APB, Load/Store, Branch/Jump 및 FPGA 실물 검증은 제외합니다. LUI는 피연산자 준비용입니다.
- Functional Coverage 100% 및 Mutation 2/2는 정의한 범위에 한정됩니다.
- 다중 Seed Regression, RTL Code Coverage는 미수행입니다. 랜덤 Scoreboard 자체는 유지했고 독립적인 Directed Checker를 추가했습니다.
- 배포용 Mutation 생성 스크립트의 소스 일치는 확인했으나 해당 스크립트로 VCS를 다시 실행하지 않았습니다.
- 과거 발표 로그와 제출 소스의 줄 번호가 다르므로 당시 실행본의 완전한 일치는 확정하지 않습니다.

## 9. Source & Attribution

팀 공동 산출물과 교육 과정 코드를 포함하며 추가 검증 코드 및 문서 정리에 AI 지원을 활용했습니다. 별도의 포괄적 LICENSE는 부여하지 않습니다. 팀·교육기관 자료의 공개 및 재배포 권한은 별도 확인이 필요합니다. [출처 및 공개 범위](docs/source-review.md)
