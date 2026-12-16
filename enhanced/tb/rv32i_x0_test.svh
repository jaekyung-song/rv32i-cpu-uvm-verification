
class rv32i_x0_sequence extends uvm_sequence #(rv32i_seq_item);
    `uvm_object_utils(rv32i_x0_sequence)

    function new(string name = "rv32i_x0_sequence");
        super.new(name);
    endfunction

    task send_case(
        input string tc_name,
        input instr_e op,
        input logic [4:0] rd,
        input logic [4:0] rs1,
        input logic [4:0] rs2,
        input logic [31:0] a,
        input logic [31:0] b,
        input logic [11:0] imm
    );
        rv32i_seq_item req;

        req = rv32i_seq_item::type_id::create(tc_name);

        start_item(req);

        req.instr = op;
        req.opcode = is_rtype(op) ? OP_RTYPE : OP_ITYPE;
        req.rd = rd;
        req.rs1 = rs1;
        req.rs2 = rs2;
        req.rs1_data = a;
        req.rs2_data = b;
        req.imm12 = imm;
        req.shamt = 0;
        req.instr_code = req.encode_instr();

        finish_item(req);
    endtask

    virtual task body();

        send_case("TC01", ITYPE_ADDI,
                  0, 0, 0, 0, 0, 12'h001);

        send_case("TC02", ITYPE_ADDI,
                  5, 0, 0, 0, 0, 12'h000);

        send_case("TC03", RTYPE_ADD,
                  0, 1, 2,
                  32'h12345678, 32'h11111111, 0);

        send_case("TC04", RTYPE_ADD,
                  6, 0, 0, 0, 0, 0);

        send_case("TC05", RTYPE_ADD,
                  7, 1, 0, 32'h12345678, 0, 0);

        send_case("TC06", ITYPE_ADDI,
                  8, 0, 0, 0, 0, 12'hFFF);

    endtask
endclass


class rv32i_x0_checker extends uvm_subscriber #(rv32i_seq_item);
    `uvm_component_utils(rv32i_x0_checker)

    int seen = 0;
    int passed = 0;

    logic [31:0] expected_code[6] = '{
        32'h00100013,
        32'h00000293,
        32'h00208033,
        32'h00000333,
        32'h000083B3,
        32'hFFF00413
    };

    logic [31:0] expected_result[6] = '{
        32'h00000001,
        32'h00000000,
        32'h23456789,
        32'h00000000,
        32'h12345678,
        32'hFFFFFFFF
    };

    function new(string name = "X0_CHECKER",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction

    virtual function void write(rv32i_seq_item t);
        int idx;
        bit ok;

        idx = seen;
        seen++;

        if (idx >= 6) begin
            `uvm_error("X0_CHECK", "Unexpected transaction")
            return;
        end

        ok = 1;

        if (t.instr_code !== expected_code[idx])
            ok = 0;

        if (t.alu_result !== expected_result[idx])
            ok = 0;

        if (expected_code[idx][19:15] == 0)
            if (t.rf_rd1 !== 32'd0)
                ok = 0;

        if (expected_code[idx][6:0] == OP_RTYPE &&
            expected_code[idx][24:20] == 0)
            if (t.rf_rd2 !== 32'd0)
                ok = 0;

        if (expected_code[idx][11:7] != 0)
            if (t.rd_data !== expected_result[idx])
                ok = 0;

        if (ok) begin
            passed++;
            `uvm_info("X0_CHECK",
                $sformatf("TC%02d PASS code=%08h alu=%08h rd=%08h",
                    idx+1, t.instr_code,
                    t.alu_result, t.rd_data),
                UVM_NONE)
        end
        else begin
            `uvm_error("X0_CHECK",
                $sformatf("TC%02d FAIL", idx+1))
        end
    endfunction
endclass


class rv32i_x0_test extends uvm_test;
    `uvm_component_utils(rv32i_x0_test)

    rv32i_environment env;
    rv32i_x0_sequence seq;
    rv32i_x0_checker checker_x0;

    function new(string name = "rv32i_x0_test",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        env = rv32i_environment::type_id::create("ENV", this);
        seq = rv32i_x0_sequence::type_id::create("SEQ");
        checker_x0 = rv32i_x0_checker::type_id::create(
            "X0_CHECKER", this);
    endfunction

    virtual function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);

        env.rv32i_agt.rv32i_mon.send.connect(
            checker_x0.analysis_export);
    endfunction

    virtual task run_phase(uvm_phase phase);
        phase.raise_objection(this);

        seq.start(env.rv32i_agt.rv32i_sqr);

        #20;

        if (checker_x0.seen != 6 ||
            checker_x0.passed != 6 ||
            env.rv32i_scb.pass_cnt != 6 ||
            env.rv32i_scb.fail_cnt != 0)
            `uvm_fatal("X0_RESULT", "x0 verification failed")

        `uvm_info("X0_RESULT",
            "X0 DIRECTED TEST: 6/6 PASS",
            UVM_NONE)

        phase.drop_objection(this);
    endtask
endclass
