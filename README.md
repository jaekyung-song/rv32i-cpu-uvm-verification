# RV32I CPU UVM Verification

**RV32I CPU R-Type / I-Type 기능 검증 · SystemVerilog / UVM**

32비트 RV32I Multi-Cycle CPU의 정수 산술·논리·비교·시프트 명령어 19종을 대상으로 Constrained Random Verification을 수행하고, x0 레지스터 불변성 및 경계값 검증을 추가한 프로젝트입니다. 별도 RTL 복사본에 오류를 주입해 기존 Scoreboard와 추가 Checker의 오류 검출 능력도 확인했습니다.

`RV32I` · `SystemVerilog` · `UVM 1.2` · `Synopsys VCS` · `Verdi` · `Functional Coverage`

**프로젝트 유형:** 4인 팀 프로젝트 (발표자료 작성일 2026.09.16) · **개인 담당:** R-Type / I-Type UVM 검증 · **독립 재검증 및 보완:** 2026.12.16

[개인 기여도](#1-contribution) · [검증 구조](#3-verification-architecture) · [검증 결과](#5-verification--results) · [실행 가이드](docs/build.md)

| Constrained Random | Functional Coverage | Directed Tests | Mutation Detection |
| :---: | :---: | :---: | :---: |
| **200,000/200,000** PASS | **100%** | **40/40** PASS | **2/2** 검출 |
| 19종 명령어 | 기존 정의 항목 기준 | x0 6 + 경계값 34 | 선정 오류 2종 기준 |

## 1. Contribution

| 구분 | 담당 및 수행 내용 |
| --- | --- |
| 팀 프로젝트 | CPU 및 APB 통합 RTL은 팀 산출물이며, 개인 담당은 R-Type / I-Type UVM 검증 |
| 독립 재현 | 기존 소스·Makefile을 별도 작업 폴더에 복사하여 VCS 재컴파일 및 200,000회 검증 결과 재현 |
| 검증 보완 | AI 지원을 활용해 x0 전용 Sequence/Checker 6종, 경계값 전용 Sequence/Checker 34종 및 테스트 선택 기능 추가·적용 |
| 검증 신뢰성 | 정상 RTL을 보존한 별도 복사본에서 SLT/SRA 오류 주입, 기존 Scoreboard와 추가 Checker 검출 여부 확인 |
| 증빙 | Verdi 파형 확인, 원본 로그 보존 및 정량 결과 교차 검토 |

CPU 및 APB 시스템을 독자 설계하거나 팀 발표 전체를 직접 수행한 것으로 주장하지 않습니다. 상세 출처 및 변경 구분은 [Source Provenance & Review](docs/source-review.md)를 참고해 주세요.

## 2. Development Environment

| 항목 | 사양 |
| --- | --- |
| DUT | RV32I Multi-Cycle CPU (`rv32i_cpu`) |
| Language / Methodology | SystemVerilog / UVM 1.2 |
| Simulator | Synopsys VCS W-2024.09-SP1 |
| Waveform | Synopsys Verdi W-2024.09-SP2, FSDB |
| Clock / Timescale | 100 MHz (10 ns) / 1 ns · 1 ps |
| Execution | Linux, Makefile, MobaXterm SSH |

## 3. Verification Architecture

```mermaid
flowchart LR
    subgraph TB[UVM Testbench]
        T[Test] --> S[Sequence]
        S --> Q[Sequencer]
        Q --> D[Driver]
        M[Monitor] -->|analysis port| SC[Scoreboard]
        M -->|analysis port| C[Functional Coverage]
        M -->|directed mode| K[Dedicated Checker]
    end
    D -->|Instruction / check_en| IF[Virtual Interface]
    IF --> CPU[RV32I CPU]
    subgraph DUT[RTL under test]
        CPU --> CU[Control Unit]
        CPU --> DP[Datapath / ALU / Register File]
    end
    CU -->|FSM state| IF
    DP -->|Operand / ALU / Write Back| IF
    IF --> M
```

Driver는 `LUI` + `ADDI` 명령어를 실행하여 피연산자를 준비하고 검증 대상 명령어를 구동합니다. Monitor는 `check_en=1` 및 EXECUTE 상태에서 내부 데이터 경로를 샘플링하고, 다음 상승 에지 이후 목적 레지스터 결과를 수집합니다. Scoreboard는 연산 결과와 내부 제어·데이터 경로를 비교하며, Coverage는 명령어·레지스터·시프트 등의 조합을 수집합니다.

| Type | 검증 대상 |
| --- | --- |
| R-Type (10) | ADD, SUB, SLL, SLT, SLTU, XOR, SRL, SRA, OR, AND |
| I-Type (9) | ADDI, SLLI, SLTI, SLTIU, XORI, SRLI, SRAI, ORI, ANDI |

Load / Store, Branch, Jump, APB 연동은 이번 개인 검증 범위에 포함하지 않습니다. LUI는 피연산자 준비에만 사용합니다.

## 4. Verification Strategy

| 검증 방식 | 핵심 검증 항목 |
| --- | --- |
| Constrained Random | 명령어·레지스터·피연산자·Immediate의 유효 조합 생성 |
| Functional Coverage | 19종 명령어, 레지스터 Cross, Shift Amount, Immediate 영역 |
| x0 Directed | 쓰기 시도 후 실제 `rf_rd1` / `rf_rd2` 읽기값 확인 |
| Boundary Directed | 32비트 wrap-around, Immediate -2048/+2047, Shift 0/31 및 하위 5비트, Signed/Unsigned 비교 |
| Mutation | SLT signed → unsigned, SRA arithmetic → logical 오류 검출 |

**핵심 개선:** 원본 `rd_data`는 rd=x0일 때 0으로 대입되므로 그것만으로 x0 불변성을 보증할 수 없습니다. 신규 Checker는 실제 레지스터 읽기 경로와 이후 목적 레지스터 결과를 확인합니다. 경계값 테스트에는 고정된 예상 명령어 코드와 연산 결과를 비교하는 별도 Checker를 추가했습니다.

## 5. Verification & Results

2026년 12월 16일 VCS 실행 로그 기준입니다.

| Test | PASS | FAIL | UVM Warning / Error / Fatal |
| --- | ---: | ---: | --- |
| Baseline Random | 200,000 | 0 | 0 / 0 / 0 |
| x0 Directed | 6 | 0 | 0 / 0 / 0 |
| Boundary Directed | 34 | 0 | 0 / 0 / 0 |

Baseline Overall Functional Coverage는 100%이며, x0와 Boundary 단독 실행은 각각 7.95% 및 26.10%입니다. Directed Test는 특정 기능·경계값 검증이 목적이므로 단독 실행에서 100% Coverage를 요구하지 않습니다. Boundary 실행에서 R-Type 및 I-Type 명령어 커버리지는 각각 100%였습니다.

| Mutation | 검출된 TC | UVM Error / Fatal | 판정 |
| --- | --- | --- | --- |
| MUT01 — SLT / SLTI | TC21, TC22, TC26 | 12 / 1 | 오류 검출 성공 |
| MUT02 — SRA / SRAI | TC12, TC18 | 8 / 1 | 오류 검출 성공 |

오류 주입 실행의 UVM_ERROR와 UVM_FATAL은 의도된 검출 결과입니다. 정상 RTL 검증의 실패로 합산하지 않습니다.

전체 Baseline 로그의 Sequence, Monitor 및 Scoreboard 명령어 코드·종류 200,000개를 오프라인에서 순서대로 비교한 결과 모두 일치했습니다. 이는 실행 로그의 사후 대조이며 랜덤 Scoreboard 자체를 독립 모델로 재설계한 것은 아닙니다.

상세 결과: [검증 기록](docs/verification.md) · [실행별 요약 CSV](results/run-summary.csv) · [Baseline 명령어별 빈도](results/baseline/instruction-counts.csv) · [로그 대조 결과](results/baseline/log-audit.txt)

## 6. Waveform Analysis

### x0 Register — Write Attempt & Readback

![x0 write attempt and readback](docs/waveforms/x0.png)

`ADD x0, x1, x2`의 ALU 결과는 `0x23456789`이나, 뒤이어 `ADD x6, x0, x0`에서 실제 두 읽기 신호는 모두 0입니다. `rd_data`만을 확인하는 방식의 한계를 보완합니다.

### Signed / Unsigned Comparison

![Signed vs unsigned boundary cases](docs/waveforms/signed-unsigned.png)

같은 피연산자 `0x80000000` / `0x7FFFFFFF`를 SLT에서는 Signed로, SLTU에서는 Unsigned로 해석하여 각각 1, 0을 얻습니다. 화면에서 일부 값이 축약되어 표시되므로 전체 수치는 [Boundary 로그 발췌](results/directed/boundary-simulation-excerpt.txt)를 근거로 합니다.

추가 파형: [ADD](docs/waveforms/add.png) · [SRLI](docs/waveforms/srli.png) · [ADDI](docs/waveforms/addi.png) · [SRAI](docs/waveforms/srai.png)

## 7. Build & Reproduce

[실행 가이드](docs/build.md)를 참고해 주세요. VCS 및 Verdi가 설치된 라이선스 환경에서 실행합니다.

```text
rv32i-cpu-uvm-verification/
├── baseline/    # 원본 재현용 RTL / UVM / Makefile
├── enhanced/    # 정상 RTL + 추가 Directed Test 2종
├── mutation/    # 실제 오류 주입 변경 사항 (patch)
├── scripts/     # 격리된 mutation 작업본 생성 도구
├── results/     # 검증 로그 발췌, TC별 결과 및 집계
└── docs/        # 파형, 빌드 가이드, 소스 검토 기록
```

원래 실행 시 사용한 상대 경로와 Makefile을 보존하기 위해 `baseline/` 및 `enhanced/`를 독립적으로 컴파일 가능한 구조로 유지했습니다. 대용량 원본 로그, FSDB, VCS 빌드 결과물은 별도 보관하며 저장소에는 포함하지 않습니다.

## 8. Limitations

- Functional Coverage 100%는 정의된 covergroup/bin/cross 기준이며 CPU 전체 기능 또는 RTL Code Coverage 100%가 아닙니다.
- 랜덤 테스트는 확보된 1회 실행의 결과이며, 다중 Seed Regression 및 RTL Code Coverage는 수행하지 않았습니다.
- 오류 검출률 100%는 선정한 Mutation 2종에 한정됩니다. 전체 가능한 RTL 결함의 검출률을 의미하지 않습니다.
- APB/Load/Store/Branch/Jump, FPGA 실물 검증은 개인 재검증 범위 밖입니다.
- 발표자료 기록과 현재 재현 소스의 줄 번호가 달라 당시 실행 버전의 완전한 일치 여부는 확정할 수 없습니다. 현재 수치는 12월 16일 실행 로그에 근거합니다.

## 9. Source & Attribution

본 프로젝트에는 팀 공동 산출물과 교육 과정에서 사용한 코드가 포함됩니다. 개인 담당 범위와 12월 재검증·추가 검증 내용을 구분합니다. 추가 검증 코드 및 문서 정리에 AI 지원을 활용했습니다.

별도의 포괄적 사용 허가를 부여하는 LICENSE 파일은 포함하지 않습니다. 제3자 또는 팀 공동 자료의 재배포·공개 권한은 별도 확인이 필요합니다. 공개 전 검토 사항은 [Source Provenance & Review](docs/source-review.md)를 참고해 주세요.
