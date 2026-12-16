
class rv32i_boundary_sequence
    extends uvm_sequence #(rv32i_seq_item);

    `uvm_object_utils(rv32i_boundary_sequence)

    function new(string name = "rv32i_boundary_sequence");
        super.new(name);
    endfunction

    task send_case(
        input instr_e op,
        input logic [31:0] a,
        input logic [31:0] b,
        input logic [4:0] rs2,
        input logic [11:0] imm,
        input logic [4:0] shamt
    );
        rv32i_seq_item req;

        req = rv32i_seq_item::type_id::create("req");

        start_item(req);

        req.instr = op;
        req.opcode = is_rtype(op) ? OP_RTYPE : OP_ITYPE;
        req.rs1 = 5'd1;
        req.rs2 = rs2;
        req.rd = 5'd3;
        req.rs1_data = a;
        req.rs2_data = b;
        req.imm12 = imm;
        req.shamt = shamt;
        req.instr_code = req.encode_instr();

        finish_item(req);
    endtask

    virtual task body();
        send_case(RTYPE_ADD, 32'h7FFFFFFF, 32'h00000001, 5'd2, 12'h000, 5'd0);
        send_case(RTYPE_ADD, 32'hFFFFFFFF, 32'h00000001, 5'd2, 12'h000, 5'd0);
        send_case(RTYPE_SUB, 32'h00000000, 32'h00000001, 5'd2, 12'h000, 5'd0);
        send_case(RTYPE_SUB, 32'h80000000, 32'h00000001, 5'd2, 12'h000, 5'd0);
        send_case(ITYPE_ADDI, 32'h00000000, 32'h00000000, 5'd0, 12'h800, 5'd0);
        send_case(ITYPE_ADDI, 32'h00000000, 32'h00000000, 5'd0, 12'h7FF, 5'd0);
        send_case(ITYPE_ADDI, 32'h7FFFFFFF, 32'h00000000, 5'd0, 12'h001, 5'd0);
        send_case(RTYPE_SLL, 32'h00000001, 32'h0000001F, 5'd2, 12'h000, 5'd0);
        send_case(RTYPE_SLL, 32'h80000000, 32'h00000020, 5'd2, 12'h000, 5'd0);
        send_case(RTYPE_SRL, 32'h80000000, 32'h0000001F, 5'd2, 12'h000, 5'd0);
        send_case(RTYPE_SRL, 32'h80000000, 32'h00000020, 5'd2, 12'h000, 5'd0);
        send_case(RTYPE_SRA, 32'h80000000, 32'h0000001F, 5'd2, 12'h000, 5'd0);
        send_case(RTYPE_SRA, 32'h7FFFFFFF, 32'h0000001F, 5'd2, 12'h000, 5'd0);
        send_case(ITYPE_SLLI, 32'h00000001, 32'h00000000, 5'd0, 12'h000, 5'd31);
        send_case(ITYPE_SLLI, 32'hAAAAAAAA, 32'h00000000, 5'd0, 12'h000, 5'd0);
        send_case(ITYPE_SRLI, 32'h80000000, 32'h00000000, 5'd0, 12'h000, 5'd31);
        send_case(ITYPE_SRLI, 32'h80000000, 32'h00000000, 5'd0, 12'h000, 5'd0);
        send_case(ITYPE_SRAI, 32'h80000000, 32'h00000000, 5'd0, 12'h000, 5'd31);
        send_case(ITYPE_SRAI, 32'h80000000, 32'h00000000, 5'd0, 12'h000, 5'd0);
        send_case(ITYPE_SRAI, 32'h7FFFFFFF, 32'h00000000, 5'd0, 12'h000, 5'd31);
        send_case(RTYPE_SLT, 32'h80000000, 32'h7FFFFFFF, 5'd2, 12'h000, 5'd0);
        send_case(RTYPE_SLT, 32'h7FFFFFFF, 32'h80000000, 5'd2, 12'h000, 5'd0);
        send_case(RTYPE_SLTU, 32'h80000000, 32'h7FFFFFFF, 5'd2, 12'h000, 5'd0);
        send_case(RTYPE_SLTU, 32'h7FFFFFFF, 32'h80000000, 5'd2, 12'h000, 5'd0);
        send_case(ITYPE_SLTI, 32'h80000000, 32'h00000000, 5'd0, 12'hFFF, 5'd0);
        send_case(ITYPE_SLTI, 32'h00000000, 32'h00000000, 5'd0, 12'hFFF, 5'd0);
        send_case(ITYPE_SLTIU, 32'h00000000, 32'h00000000, 5'd0, 12'hFFF, 5'd0);
        send_case(ITYPE_SLTIU, 32'hFFFFFFFF, 32'h00000000, 5'd0, 12'hFFF, 5'd0);
        send_case(RTYPE_AND, 32'hFFFFFFFF, 32'h00000000, 5'd2, 12'h000, 5'd0);
        send_case(RTYPE_OR, 32'h80000000, 32'h00000001, 5'd2, 12'h000, 5'd0);
        send_case(RTYPE_XOR, 32'hFFFFFFFF, 32'hFFFFFFFF, 5'd2, 12'h000, 5'd0);
        send_case(ITYPE_ANDI, 32'hFFFFFFFF, 32'h00000000, 5'd0, 12'h800, 5'd0);
        send_case(ITYPE_ORI, 32'h00000000, 32'h00000000, 5'd0, 12'h7FF, 5'd0);
        send_case(ITYPE_XORI, 32'hAAAAAAAA, 32'h00000000, 5'd0, 12'hFFF, 5'd0);
    endtask
endclass


class rv32i_boundary_checker
    extends uvm_subscriber #(rv32i_seq_item);

    `uvm_component_utils(rv32i_boundary_checker)

    int seen = 0;
    int passed = 0;

    function new(string name = "BOUNDARY_CHECKER",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction

    virtual function void write(rv32i_seq_item t);
        string tc;
        logic [31:0] code, a, b, result;
        bit ok;

        case (seen)
            0: begin
                tc = "TC01_ADD";
                code = 32'h002081B3;
                a = 32'h7FFFFFFF;
                b = 32'h00000001;
                result = 32'h80000000;
            end
            1: begin
                tc = "TC02_ADD";
                code = 32'h002081B3;
                a = 32'hFFFFFFFF;
                b = 32'h00000001;
                result = 32'h00000000;
            end
            2: begin
                tc = "TC03_SUB";
                code = 32'h402081B3;
                a = 32'h00000000;
                b = 32'h00000001;
                result = 32'hFFFFFFFF;
            end
            3: begin
                tc = "TC04_SUB";
                code = 32'h402081B3;
                a = 32'h80000000;
                b = 32'h00000001;
                result = 32'h7FFFFFFF;
            end
            4: begin
                tc = "TC05_ADDI";
                code = 32'h80008193;
                a = 32'h00000000;
                b = 32'h00000000;
                result = 32'hFFFFF800;
            end
            5: begin
                tc = "TC06_ADDI";
                code = 32'h7FF08193;
                a = 32'h00000000;
                b = 32'h00000000;
                result = 32'h000007FF;
            end
            6: begin
                tc = "TC07_ADDI";
                code = 32'h00108193;
                a = 32'h7FFFFFFF;
                b = 32'h00000000;
                result = 32'h80000000;
            end
            7: begin
                tc = "TC08_SLL";
                code = 32'h002091B3;
                a = 32'h00000001;
                b = 32'h0000001F;
                result = 32'h80000000;
            end
            8: begin
                tc = "TC09_SLL";
                code = 32'h002091B3;
                a = 32'h80000000;
                b = 32'h00000020;
                result = 32'h80000000;
            end
            9: begin
                tc = "TC10_SRL";
                code = 32'h0020D1B3;
                a = 32'h80000000;
                b = 32'h0000001F;
                result = 32'h00000001;
            end
            10: begin
                tc = "TC11_SRL";
                code = 32'h0020D1B3;
                a = 32'h80000000;
                b = 32'h00000020;
                result = 32'h80000000;
            end
            11: begin
                tc = "TC12_SRA";
                code = 32'h4020D1B3;
                a = 32'h80000000;
                b = 32'h0000001F;
                result = 32'hFFFFFFFF;
            end
            12: begin
                tc = "TC13_SRA";
                code = 32'h4020D1B3;
                a = 32'h7FFFFFFF;
                b = 32'h0000001F;
                result = 32'h00000000;
            end
            13: begin
                tc = "TC14_SLLI";
                code = 32'h01F09193;
                a = 32'h00000001;
                b = 32'h00000000;
                result = 32'h80000000;
            end
            14: begin
                tc = "TC15_SLLI";
                code = 32'h00009193;
                a = 32'hAAAAAAAA;
                b = 32'h00000000;
                result = 32'hAAAAAAAA;
            end
            15: begin
                tc = "TC16_SRLI";
                code = 32'h01F0D193;
                a = 32'h80000000;
                b = 32'h00000000;
                result = 32'h00000001;
            end
            16: begin
                tc = "TC17_SRLI";
                code = 32'h0000D193;
                a = 32'h80000000;
                b = 32'h00000000;
                result = 32'h80000000;
            end
            17: begin
                tc = "TC18_SRAI";
                code = 32'h41F0D193;
                a = 32'h80000000;
                b = 32'h00000000;
                result = 32'hFFFFFFFF;
            end
            18: begin
                tc = "TC19_SRAI";
                code = 32'h4000D193;
                a = 32'h80000000;
                b = 32'h00000000;
                result = 32'h80000000;
            end
            19: begin
                tc = "TC20_SRAI";
                code = 32'h41F0D193;
                a = 32'h7FFFFFFF;
                b = 32'h00000000;
                result = 32'h00000000;
            end
            20: begin
                tc = "TC21_SLT";
                code = 32'h0020A1B3;
                a = 32'h80000000;
                b = 32'h7FFFFFFF;
                result = 32'h00000001;
            end
            21: begin
                tc = "TC22_SLT";
                code = 32'h0020A1B3;
                a = 32'h7FFFFFFF;
                b = 32'h80000000;
                result = 32'h00000000;
            end
            22: begin
                tc = "TC23_SLTU";
                code = 32'h0020B1B3;
                a = 32'h80000000;
                b = 32'h7FFFFFFF;
                result = 32'h00000000;
            end
            23: begin
                tc = "TC24_SLTU";
                code = 32'h0020B1B3;
                a = 32'h7FFFFFFF;
                b = 32'h80000000;
                result = 32'h00000001;
            end
            24: begin
                tc = "TC25_SLTI";
                code = 32'hFFF0A193;
                a = 32'h80000000;
                b = 32'h00000000;
                result = 32'h00000001;
            end
            25: begin
                tc = "TC26_SLTI";
                code = 32'hFFF0A193;
                a = 32'h00000000;
                b = 32'h00000000;
                result = 32'h00000000;
            end
            26: begin
                tc = "TC27_SLTIU";
                code = 32'hFFF0B193;
                a = 32'h00000000;
                b = 32'h00000000;
                result = 32'h00000001;
            end
            27: begin
                tc = "TC28_SLTIU";
                code = 32'hFFF0B193;
                a = 32'hFFFFFFFF;
                b = 32'h00000000;
                result = 32'h00000000;
            end
            28: begin
                tc = "TC29_AND";
                code = 32'h0020F1B3;
                a = 32'hFFFFFFFF;
                b = 32'h00000000;
                result = 32'h00000000;
            end
            29: begin
                tc = "TC30_OR";
                code = 32'h0020E1B3;
                a = 32'h80000000;
                b = 32'h00000001;
                result = 32'h80000001;
            end
            30: begin
                tc = "TC31_XOR";
                code = 32'h0020C1B3;
                a = 32'hFFFFFFFF;
                b = 32'hFFFFFFFF;
                result = 32'h00000000;
            end
            31: begin
                tc = "TC32_ANDI";
                code = 32'h8000F193;
                a = 32'hFFFFFFFF;
                b = 32'h00000000;
                result = 32'hFFFFF800;
            end
            32: begin
                tc = "TC33_ORI";
                code = 32'h7FF0E193;
                a = 32'h00000000;
                b = 32'h00000000;
                result = 32'h000007FF;
            end
            33: begin
                tc = "TC34_XORI";
                code = 32'hFFF0C193;
                a = 32'hAAAAAAAA;
                b = 32'h00000000;
                result = 32'h55555555;
            end
            default: begin
                `uvm_fatal("BOUNDARY_CHECK",
                           "Unexpected transaction")
            end
        endcase

        seen++;
        ok = 1;

        if (t.instr_code !== code) ok = 0;
        if (t.rf_rd1 !== a) ok = 0;

        if (code[6:0] == 7'h33)
            if (t.rf_rd2 !== b) ok = 0;

        if (t.rf_we !== 1'b1) ok = 0;
        if (t.alu_result !== result) ok = 0;
        if (t.wb_muxout !== result) ok = 0;
        if (t.rd_data !== result) ok = 0;

        if (ok) begin
            passed++;

            `uvm_info("BOUNDARY_CHECK",
                $sformatf(
                    "%s PASS code=%08h expected=%08h actual=%08h",
                    tc, code, result, t.rd_data),
                UVM_NONE)
        end
        else begin
            `uvm_error("BOUNDARY_CHECK",
                $sformatf(
                    "%s FAIL code=%08h actual_code=%08h expected=%08h alu=%08h wb=%08h rd=%08h",
                    tc, code, t.instr_code, result,
                    t.alu_result, t.wb_muxout, t.rd_data))
        end
    endfunction
endclass


class rv32i_boundary_test extends uvm_test;

    `uvm_component_utils(rv32i_boundary_test)

    rv32i_environment env;
    rv32i_boundary_sequence seq;
    rv32i_boundary_checker boundary_checker;

    function new(string name = "rv32i_boundary_test",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        env = rv32i_environment::type_id::create("ENV", this);
        seq = rv32i_boundary_sequence::type_id::create("SEQ");

        boundary_checker =
            rv32i_boundary_checker::type_id::create(
                "BOUNDARY_CHECKER", this);
    endfunction

    virtual function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);

        env.rv32i_agt.rv32i_mon.send.connect(
            boundary_checker.analysis_export);
    endfunction

    virtual task run_phase(uvm_phase phase);
        phase.raise_objection(this);

        seq.start(env.rv32i_agt.rv32i_sqr);

        #20;

        if (boundary_checker.seen != 34 ||
            boundary_checker.passed != 34 ||
            env.rv32i_scb.pass_cnt != 34 ||
            env.rv32i_scb.fail_cnt != 0)
            `uvm_fatal("BOUNDARY_RESULT",
                       "Boundary verification failed")

        `uvm_info("BOUNDARY_RESULT",
                  "BOUNDARY DIRECTED TEST: 34/34 PASS",
                  UVM_NONE)

        phase.drop_objection(this);
    endtask

endclass
