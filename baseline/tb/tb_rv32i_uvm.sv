`include "uvm_macros.svh"
import uvm_pkg::*;
import rv32i_pkg::*;

interface rv32i_if(input logic clk);
    logic rst_n;
    logic [31:0] instr_code;
    logic [2:0] c_state;
    logic [31:0] rs1_data;
    logic [31:0] rs2_data;
    logic [31:0] rf_rd1;
    logic [31:0] rf_rd2;
    logic [31:0] imm_extend;
    logic [31:0] dec2exe_rs1;
    logic [31:0] dec2exe_rs2;
    logic [31:0] dec2exe_imm;
    logic [31:0] alusrc_muxout;
    logic rf_we;
    logic alusrc_sel;
    logic [2:0] rf_srcsel;
    logic [3:0] alu_control;
    logic [31:0] alu_result;
    logic [31:0] wb_muxout;
    logic [31:0] rd_data;
    logic check_en;
endinterface

typedef enum logic [4:0] {
    RTYPE_ADD,
    RTYPE_SUB,
    RTYPE_SLL,
    RTYPE_SLT,
    RTYPE_SLTU,
    RTYPE_XOR,
    RTYPE_SRL,
    RTYPE_SRA,
    RTYPE_OR,
    RTYPE_AND,
    ITYPE_ADDI,
    ITYPE_SLLI,
    ITYPE_SLTI,
    ITYPE_SLTIU,
    ITYPE_XORI,
    ITYPE_SRLI,
    ITYPE_SRAI,
    ITYPE_ORI,
    ITYPE_ANDI,
    INSTR_INVALID
} instr_e;

function bit is_rtype(instr_e instr);
    case (instr)
        RTYPE_ADD,
        RTYPE_SUB,
        RTYPE_SLL,
        RTYPE_SLT,
        RTYPE_SLTU,
        RTYPE_XOR,
        RTYPE_SRL,
        RTYPE_SRA,
        RTYPE_OR,
        RTYPE_AND:
            return 1'b1;
        default:
            return 1'b0;
    endcase
endfunction

function bit is_itype(instr_e instr);
    case (instr)
        ITYPE_ADDI,
        ITYPE_SLLI,
        ITYPE_SLTI,
        ITYPE_SLTIU,
        ITYPE_XORI,
        ITYPE_SRLI,
        ITYPE_SRAI,
        ITYPE_ORI,
        ITYPE_ANDI:
            return 1'b1;
        default:
            return 1'b0;
    endcase
endfunction

function bit is_shift_itype(instr_e instr);
    case (instr)
        ITYPE_SLLI,
        ITYPE_SRLI,
        ITYPE_SRAI:
            return 1'b1;
        default:
            return 1'b0;
    endcase
endfunction

function string instr_name(instr_e instr);
    case (instr)
        RTYPE_ADD:   return "ADD";
        RTYPE_SUB:   return "SUB";
        RTYPE_SLL:   return "SLL";
        RTYPE_SLT:   return "SLT";
        RTYPE_SLTU:  return "SLTU";
        RTYPE_XOR:   return "XOR";
        RTYPE_SRL:   return "SRL";
        RTYPE_SRA:   return "SRA";
        RTYPE_OR:    return "OR";
        RTYPE_AND:   return "AND";
        ITYPE_ADDI:  return "ADDI";
        ITYPE_SLLI:  return "SLLI";
        ITYPE_SLTI:  return "SLTI";
        ITYPE_SLTIU: return "SLTIU";
        ITYPE_XORI:  return "XORI";
        ITYPE_SRLI:  return "SRLI";
        ITYPE_SRAI:  return "SRAI";
        ITYPE_ORI:   return "ORI";
        ITYPE_ANDI:  return "ANDI";
        default:
            return "INVALID";
    endcase
endfunction

function instr_e decode_instr(logic [31:0] instr_code);
    opcode_e opcode;
    logic [2:0] funct3;
    opcode = opcode_e'(instr_code[6:0]);
    funct3 = instr_code[14:12];
    if (opcode == OP_RTYPE) begin
        case ({instr_code[30], funct3})
            4'b0_000: return RTYPE_ADD;
            4'b1_000: return RTYPE_SUB;
            4'b0_001: return RTYPE_SLL;
            4'b0_010: return RTYPE_SLT;
            4'b0_011: return RTYPE_SLTU;
            4'b0_100: return RTYPE_XOR;
            4'b0_101: return RTYPE_SRL;
            4'b1_101: return RTYPE_SRA;
            4'b0_110: return RTYPE_OR;
            4'b0_111: return RTYPE_AND;
            default:  return INSTR_INVALID;
        endcase
    end
    else if (opcode == OP_ITYPE) begin
        case (funct3)
            3'b000: return ITYPE_ADDI;
            3'b001: return ITYPE_SLLI;
            3'b010: return ITYPE_SLTI;
            3'b011: return ITYPE_SLTIU;
            3'b100: return ITYPE_XORI;
            3'b101: begin
                if (instr_code[30])
                    return ITYPE_SRAI;
                else
                    return ITYPE_SRLI;
            end
            3'b110: return ITYPE_ORI;
            3'b111: return ITYPE_ANDI;
            default: return INSTR_INVALID;
        endcase
    end
    return INSTR_INVALID;
endfunction

class rv32i_seq_item extends uvm_sequence_item;
    rand opcode_e opcode;
    rand instr_e instr;
    rand logic [4:0] rs1;
    rand logic [4:0] rs2;
    rand logic [4:0] rd;
    rand logic [31:0] rs1_data;
    rand logic [31:0] rs2_data;
    rand logic [11:0] imm12;
    rand logic [4:0] shamt;
    logic [31:0] instr_code;
    logic [31:0] rf_rd1;
    logic [31:0] rf_rd2;
    logic [31:0] imm_extend;
    logic [31:0] dec2exe_rs1;
    logic [31:0] dec2exe_rs2;
    logic [31:0] dec2exe_imm;
    logic [31:0] alusrc_muxout;
    logic rf_we;
    logic alusrc_sel;
    logic [2:0] rf_srcsel;
    logic [3:0] alu_control;
    logic [31:0] alu_result;
    logic [31:0] wb_muxout;
    logic [31:0] rd_data;
    constraint c_opcode {
        opcode dist {
            OP_RTYPE := 1,
            OP_ITYPE := 1
        };
    }
    constraint c_instr {
        if (opcode == OP_RTYPE) {
            instr dist {
                RTYPE_ADD  := 1,
                RTYPE_SUB  := 1,
                RTYPE_SLL  := 1,
                RTYPE_SLT  := 1,
                RTYPE_SLTU := 1,
                RTYPE_XOR  := 1,
                RTYPE_SRL  := 1,
                RTYPE_SRA  := 1,
                RTYPE_OR   := 1,
                RTYPE_AND  := 1
            };
        }
        else {
            instr dist {
                ITYPE_ADDI  := 1,
                ITYPE_SLLI  := 1,
                ITYPE_SLTI  := 1,
                ITYPE_SLTIU := 1,
                ITYPE_XORI  := 1,
                ITYPE_SRLI  := 1,
                ITYPE_SRAI  := 1,
                ITYPE_ORI   := 1,
                ITYPE_ANDI  := 1
            };
        }
    }
    constraint c_x0 {
        if (rs1 == 5'd0)
            rs1_data == 32'd0;
        if ((opcode == OP_RTYPE) && (rs2 == 5'd0))
            rs2_data == 32'd0;
    }
    constraint c_same_reg {
        if ((opcode == OP_RTYPE) && (rs1 == rs2))
            rs2_data == rs1_data;
    }
    constraint c_field {
        if (opcode == OP_RTYPE) {
            imm12 == 12'd0;
            shamt == 5'd0;
        }
        else {
            rs2 == 5'd0;
            rs2_data == 32'd0;
            if (
                (instr == ITYPE_SLLI) ||
                (instr == ITYPE_SRLI) ||
                (instr == ITYPE_SRAI)
            ) {
                imm12 == 12'd0;
            }
            else {
                shamt == 5'd0;
            }
        }
    }
    `uvm_object_utils_begin(rv32i_seq_item)
        `uvm_field_enum(opcode_e, opcode, UVM_DEFAULT)
        `uvm_field_enum(instr_e, instr, UVM_DEFAULT)
        `uvm_field_int(rs1, UVM_DEFAULT)
        `uvm_field_int(rs2, UVM_DEFAULT)
        `uvm_field_int(rd, UVM_DEFAULT)
        `uvm_field_int(rs1_data, UVM_DEFAULT)
        `uvm_field_int(rs2_data, UVM_DEFAULT)
        `uvm_field_int(imm12, UVM_DEFAULT)
        `uvm_field_int(shamt, UVM_DEFAULT)
        `uvm_field_int(instr_code, UVM_DEFAULT)
        `uvm_field_int(rf_rd1, UVM_DEFAULT)
        `uvm_field_int(rf_rd2, UVM_DEFAULT)
        `uvm_field_int(imm_extend, UVM_DEFAULT)
        `uvm_field_int(dec2exe_rs1, UVM_DEFAULT)
        `uvm_field_int(dec2exe_rs2, UVM_DEFAULT)
        `uvm_field_int(dec2exe_imm, UVM_DEFAULT)
        `uvm_field_int(alusrc_muxout, UVM_DEFAULT)
        `uvm_field_int(rf_we, UVM_DEFAULT)
        `uvm_field_int(alusrc_sel, UVM_DEFAULT)
        `uvm_field_int(rf_srcsel, UVM_DEFAULT)
        `uvm_field_int(alu_control, UVM_DEFAULT)
        `uvm_field_int(alu_result, UVM_DEFAULT)
        `uvm_field_int(wb_muxout, UVM_DEFAULT)
        `uvm_field_int(rd_data, UVM_DEFAULT)
    `uvm_object_utils_end
    function new(string name = "rv32i_seq_item");
        super.new(name);
    endfunction
    function logic [31:0] encode_instr();
        case (instr)
            RTYPE_ADD:
                return {7'b0000000, rs2, rs1, 3'b000, rd, OP_RTYPE};
            RTYPE_SUB:
                return {7'b0100000, rs2, rs1, 3'b000, rd, OP_RTYPE};
            RTYPE_SLL:
                return {7'b0000000, rs2, rs1, 3'b001, rd, OP_RTYPE};
            RTYPE_SLT:
                return {7'b0000000, rs2, rs1, 3'b010, rd, OP_RTYPE};
            RTYPE_SLTU:
                return {7'b0000000, rs2, rs1, 3'b011, rd, OP_RTYPE};
            RTYPE_XOR:
                return {7'b0000000, rs2, rs1, 3'b100, rd, OP_RTYPE};
            RTYPE_SRL:
                return {7'b0000000, rs2, rs1, 3'b101, rd, OP_RTYPE};
            RTYPE_SRA:
                return {7'b0100000, rs2, rs1, 3'b101, rd, OP_RTYPE};
            RTYPE_OR:
                return {7'b0000000, rs2, rs1, 3'b110, rd, OP_RTYPE};
            RTYPE_AND:
                return {7'b0000000, rs2, rs1, 3'b111, rd, OP_RTYPE};
            ITYPE_ADDI:
                return {imm12, rs1, 3'b000, rd, OP_ITYPE};
            ITYPE_SLLI:
                return {7'b0000000, shamt, rs1, 3'b001, rd, OP_ITYPE};
            ITYPE_SLTI:
                return {imm12, rs1, 3'b010, rd, OP_ITYPE};
            ITYPE_SLTIU:
                return {imm12, rs1, 3'b011, rd, OP_ITYPE};
            ITYPE_XORI:
                return {imm12, rs1, 3'b100, rd, OP_ITYPE};
            ITYPE_SRLI:
                return {7'b0000000, shamt, rs1, 3'b101, rd, OP_ITYPE};
            ITYPE_SRAI:
                return {7'b0100000, shamt, rs1, 3'b101, rd, OP_ITYPE};
            ITYPE_ORI:
                return {imm12, rs1, 3'b110, rd, OP_ITYPE};
            ITYPE_ANDI:
                return {imm12, rs1, 3'b111, rd, OP_ITYPE};
            default:
                return 32'h0000_0013;
        endcase
    endfunction
    function string c2string(string name);
        return $sformatf(
            "[%s] instr=%s code=%08h rs1=x%0d rs2=x%0d rd=x%0d rs1_data=%08h rs2_data=%08h imm12=%03h shamt=%0d",
            name,
            instr_name(instr),
            instr_code,
            rs1,
            rs2,
            rd,
            rs1_data,
            rs2_data,
            imm12,
            shamt
        );
    endfunction
endclass

class rv32i_sequence extends uvm_sequence #(rv32i_seq_item);
    `uvm_object_utils(rv32i_sequence)
    rv32i_seq_item r_item;
    function new(string name = "rv32i_seq");
        super.new(name);
    endfunction
    virtual task body();
        repeat (200000) begin
            r_item = rv32i_seq_item::type_id::create("rv32i_seq_item");
            start_item(r_item);
            if (!r_item.randomize())
                `uvm_fatal("RV32I_SEQ", "Randomization Failed")
            r_item.instr_code = r_item.encode_instr();
            finish_item(r_item);
            `uvm_info(
                "SEQ",
                r_item.c2string("SEQ"),
                UVM_HIGH
            )
        end
    endtask
endclass

class rv32i_driver extends uvm_driver #(rv32i_seq_item);
    `uvm_component_utils(rv32i_driver)
    virtual rv32i_if r_if;
    rv32i_seq_item r_item;
    function new(string name = "rv32i_drv", uvm_component c = null);
        super.new(name, c);
    endfunction
    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db#(virtual rv32i_if)::get(this, "", "r_if", r_if))
            `uvm_fatal("RV32I_DRV", "Cannot access virtual interface")
    endfunction
    task execute_instr(input logic [31:0] code, input logic check);
        @(negedge r_if.clk);
        r_if.instr_code <= code;
        r_if.check_en <= check;
        @(negedge r_if.clk);
        @(negedge r_if.clk);
        @(posedge r_if.clk);
        #2;
        r_if.check_en <= 1'b0;
    endtask
    task load_reg(input logic [4:0] reg_num, input logic [31:0] reg_data);
        logic [19:0] upper20;
        logic [11:0] lower12;
        logic [31:0] rounded;
        logic [31:0] lower_value;
        logic [31:0] lui_code;
        logic [31:0] addi_code;
        if (reg_num != 5'd0) begin
            rounded = reg_data + 32'h0000_0800;
            upper20 = rounded[31:12];
            lower_value = reg_data - {upper20, 12'b0};
            lower12 = lower_value[11:0];
            lui_code = {upper20, reg_num, OP_ULTYPE};
            addi_code = {lower12, reg_num, 3'b000, reg_num, OP_ITYPE};
            execute_instr(lui_code, 1'b0);
            execute_instr(addi_code, 1'b0);
        end
    endtask
    virtual task run_phase(uvm_phase phase);
        super.run_phase(phase);
        r_if.instr_code <= 32'h0000_0013;
        r_if.check_en <= 1'b0;
        r_if.rs1_data <= 32'd0;
        r_if.rs2_data <= 32'd0;
        wait (r_if.rst_n == 1'b1);
        forever begin
            seq_item_port.get_next_item(r_item);
            load_reg(r_item.rs1, r_item.rs1_data);
            if (is_rtype(r_item.instr) && (r_item.rs2 != r_item.rs1)) begin
                load_reg(r_item.rs2, r_item.rs2_data);
            end
            r_if.rs1_data <= r_item.rs1_data;
            r_if.rs2_data <= r_item.rs2_data;
            execute_instr(r_item.instr_code, 1'b1);
            seq_item_port.item_done();
        end
    endtask
endclass

class rv32i_monitor extends uvm_monitor;
    `uvm_component_utils(rv32i_monitor)
    uvm_analysis_port #(rv32i_seq_item) send;
    virtual rv32i_if r_if;
    rv32i_seq_item r_item;
    localparam logic [2:0] EXECUTE = 3'd2;
    function new(string name = "rv32i_mon", uvm_component c = null);
        super.new(name, c);
    endfunction
    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db#(virtual rv32i_if)::get(this, "", "r_if", r_if))
            `uvm_fatal("RV32I_MON", "Cannot access virtual interface")
        send = new("WRITE", this);
    endfunction
    virtual task run_phase(uvm_phase phase);
        super.run_phase(phase);
        wait (r_if.rst_n == 1'b1);
        forever begin
            @(negedge r_if.clk);
            if ((r_if.check_en == 1'b1) && (r_if.c_state == EXECUTE)) begin
                r_item = rv32i_seq_item::type_id::create("rv32i_seq_item");
                r_item.instr_code = r_if.instr_code;
                r_item.opcode = opcode_e'(r_if.instr_code[6:0]);
                r_item.instr = decode_instr(r_if.instr_code);
                r_item.rs1 = r_if.instr_code[19:15];
                r_item.rd = r_if.instr_code[11:7];
                if (is_rtype(r_item.instr))
                    r_item.rs2 = r_if.instr_code[24:20];
                else
                    r_item.rs2 = 5'd0;
                if (is_itype(r_item.instr))
                    r_item.imm12 = r_if.instr_code[31:20];
                else
                    r_item.imm12 = 12'd0;
                if (is_shift_itype(r_item.instr))
                    r_item.shamt = r_if.instr_code[24:20];
                else
                    r_item.shamt = 5'd0;
                r_item.rs1_data = r_if.rs1_data;
                r_item.rs2_data = r_if.rs2_data;
                r_item.rf_rd1 = r_if.rf_rd1;
                r_item.rf_rd2 = r_if.rf_rd2;
                r_item.imm_extend = r_if.imm_extend;
                r_item.dec2exe_rs1 = r_if.dec2exe_rs1;
                r_item.dec2exe_rs2 = r_if.dec2exe_rs2;
                r_item.dec2exe_imm = r_if.dec2exe_imm;
                r_item.alusrc_muxout = r_if.alusrc_muxout;
                r_item.rf_we = r_if.rf_we;
                r_item.alusrc_sel = r_if.alusrc_sel;
                r_item.rf_srcsel = r_if.rf_srcsel;
                r_item.alu_control = r_if.alu_control;
                r_item.alu_result = r_if.alu_result;
                r_item.wb_muxout = r_if.wb_muxout;
                @(posedge r_if.clk);
                #1;
                r_item.rd_data = r_if.rd_data;
                send.write(r_item);
                `uvm_info(
                    "MON",
                    r_item.c2string("MON"),
                    UVM_HIGH
                )
            end
        end
    endtask
endclass

class rv32i_agent extends uvm_agent;
    `uvm_component_utils(rv32i_agent)
    rv32i_driver rv32i_drv;
    rv32i_monitor rv32i_mon;
    uvm_sequencer #(rv32i_seq_item) rv32i_sqr;
    function new(string name = "rv32i_agt", uvm_component c = null);
        super.new(name, c);
    endfunction
    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        rv32i_drv = rv32i_driver::type_id::create("DRV", this);
        rv32i_mon = rv32i_monitor::type_id::create("MON", this);
        rv32i_sqr = uvm_sequencer#(rv32i_seq_item)::type_id::create("SQR", this);
    endfunction
    virtual function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        rv32i_drv.seq_item_port.connect(rv32i_sqr.seq_item_export);
    endfunction
endclass

class rv32i_scoreboard extends uvm_scoreboard;
    `uvm_component_utils(rv32i_scoreboard)
    uvm_analysis_imp #(
        rv32i_seq_item,
        rv32i_scoreboard
    ) recv;
    int pass_cnt = 0;
    int fail_cnt = 0;
    int scb_cnt = 0;
    function new(string name = "rv32i_scb", uvm_component p = null);
        super.new(name, p);
    endfunction
    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        recv = new("READ", this);
    endfunction
    virtual function void write(rv32i_seq_item r_item);
        logic [31:0] expected_result;
        logic [31:0] expected_imm;
        logic [31:0] expected_alusrc_muxout;
        logic [31:0] expected_rd_data;
        logic [3:0] expected_alu_control;
        bit check_pass;
        scb_cnt++;
        check_pass = 1'b1;
        expected_imm = {{20{r_item.imm12[11]}}, r_item.imm12};
        expected_result = 32'd0;
        expected_alusrc_muxout = 32'd0;
        expected_alu_control = 4'b0000;
        case (r_item.instr)
            RTYPE_ADD: begin
                expected_result = r_item.rs1_data + r_item.rs2_data;
                expected_alu_control = 4'b0_000;
            end
            RTYPE_SUB: begin
                expected_result = r_item.rs1_data - r_item.rs2_data;
                expected_alu_control = 4'b1_000;
            end
            RTYPE_SLL: begin
                expected_result = r_item.rs1_data << r_item.rs2_data[4:0];
                expected_alu_control = 4'b0_001;
            end
            RTYPE_SLT: begin
                expected_result = ($signed(r_item.rs1_data) < $signed(r_item.rs2_data)) ? 32'd1 : 32'd0;
                expected_alu_control = 4'b0_010;
            end
            RTYPE_SLTU: begin
                expected_result = (r_item.rs1_data < r_item.rs2_data) ? 32'd1 : 32'd0;
                expected_alu_control = 4'b0_011;
            end
            RTYPE_XOR: begin
                expected_result = r_item.rs1_data ^ r_item.rs2_data;
                expected_alu_control = 4'b0_100;
            end
            RTYPE_SRL: begin
                expected_result = r_item.rs1_data >> r_item.rs2_data[4:0];
                expected_alu_control = 4'b0_101;
            end
            RTYPE_SRA: begin
                expected_result = $signed(r_item.rs1_data) >>> r_item.rs2_data[4:0];
                expected_alu_control = 4'b1_101;
            end
            RTYPE_OR: begin
                expected_result = r_item.rs1_data | r_item.rs2_data;
                expected_alu_control = 4'b0_110;
            end
            RTYPE_AND: begin
                expected_result = r_item.rs1_data & r_item.rs2_data;
                expected_alu_control = 4'b0_111;
            end
            ITYPE_ADDI: begin
                expected_result = r_item.rs1_data + expected_imm;
                expected_alu_control = 4'b0_000;
            end
            ITYPE_SLLI: begin
                expected_result = r_item.rs1_data << r_item.shamt;
                expected_alu_control = 4'b0_001;
            end
            ITYPE_SLTI: begin
                expected_result = ($signed(r_item.rs1_data) < $signed(expected_imm)) ? 32'd1 : 32'd0;
                expected_alu_control = 4'b0_010;
            end
            ITYPE_SLTIU: begin
                expected_result = (r_item.rs1_data < expected_imm) ? 32'd1 : 32'd0;
                expected_alu_control = 4'b0_011;
            end
            ITYPE_XORI: begin
                expected_result = r_item.rs1_data ^ expected_imm;
                expected_alu_control = 4'b0_100;
            end
            ITYPE_SRLI: begin
                expected_result = r_item.rs1_data >> r_item.shamt;
                expected_alu_control = 4'b0_101;
            end
            ITYPE_SRAI: begin
                expected_result = $signed(r_item.rs1_data) >>> r_item.shamt;
                expected_alu_control = 4'b1_101;
            end
            ITYPE_ORI: begin
                expected_result = r_item.rs1_data | expected_imm;
                expected_alu_control = 4'b0_110;
            end
            ITYPE_ANDI: begin
                expected_result = r_item.rs1_data & expected_imm;
                expected_alu_control = 4'b0_111;
            end
            default: begin
                check_pass = 1'b0;
                `uvm_error("SCB", "Invalid Instruction")
            end
        endcase
        if (is_rtype(r_item.instr))
            expected_alusrc_muxout = r_item.rs2_data;
        else
            expected_alusrc_muxout = expected_imm;
        if (
            r_item.rf_rd1 !== r_item.rs1_data) begin check_pass = 1'b0;
            `uvm_error(
                "SCB_RF_RD1",
                $sformatf(
                    "rf_rd1 expected=%08h actual=%08h",
                    r_item.rs1_data,
                    r_item.rf_rd1
                )
            )
        end
        if (
            is_rtype(r_item.instr) &&
            (
                r_item.rf_rd2 !== r_item.rs2_data)) begin check_pass = 1'b0;
            `uvm_error(
                "SCB_RF_RD2",
                $sformatf(
                    "rf_rd2 expected=%08h actual=%08h",
                    r_item.rs2_data,
                    r_item.rf_rd2
                )
            )
        end
        if (
            is_itype(r_item.instr) &&
            (
                r_item.imm_extend !== expected_imm)) begin check_pass = 1'b0;
            `uvm_error(
                "SCB_IMM_EXTEND",
                $sformatf(
                    "imm_extend expected=%08h actual=%08h",
                    expected_imm,
                    r_item.imm_extend
                )
            )
        end
        if (
            r_item.dec2exe_rs1 !== r_item.rs1_data) begin check_pass = 1'b0;
            `uvm_error(
                "SCB_DEC_RS1",
                $sformatf(
                    "dec2exe_rs1 expected=%08h actual=%08h",
                    r_item.rs1_data,
                    r_item.dec2exe_rs1
                )
            )
        end
        if (
            is_rtype(r_item.instr) &&
            (
                r_item.dec2exe_rs2 !== r_item.rs2_data)) begin check_pass = 1'b0;
            `uvm_error(
                "SCB_DEC_RS2",
                $sformatf(
                    "dec2exe_rs2 expected=%08h actual=%08h",
                    r_item.rs2_data,
                    r_item.dec2exe_rs2
                )
            )
        end
        if (
            is_itype(r_item.instr) &&
            (
                r_item.dec2exe_imm !== expected_imm)) begin check_pass = 1'b0;
            `uvm_error(
                "SCB_DEC_IMM",
                $sformatf(
                    "dec2exe_imm expected=%08h actual=%08h",
                    expected_imm,
                    r_item.dec2exe_imm
                )
            )
        end
        if (is_rtype(r_item.instr) && (r_item.alusrc_sel !== 1'b0)) begin
            check_pass = 1'b0;
            `uvm_error("SCB_ALUSRC_SEL", "R-Type alusrc_sel must be 0")
        end
        if (is_itype(r_item.instr) && (r_item.alusrc_sel !== 1'b1)) begin
            check_pass = 1'b0;
            `uvm_error("SCB_ALUSRC_SEL", "I-Type alusrc_sel must be 1")
        end
        if (
            r_item.alusrc_muxout !== expected_alusrc_muxout) begin check_pass = 1'b0;
            `uvm_error(
                "SCB_ALUSRC_MUX",
                $sformatf(
                    "alusrc_muxout expected=%08h actual=%08h",
                    expected_alusrc_muxout,
                    r_item.alusrc_muxout
                )
            )
        end
        if (
            r_item.alu_control !== expected_alu_control) begin check_pass = 1'b0;
            `uvm_error(
                "SCB_ALU_CONTROL",
                $sformatf(
                    "alu_control expected=%04b actual=%04b",
                    expected_alu_control,
                    r_item.alu_control
                )
            )
        end
        if (r_item.rf_we !== 1'b1) begin check_pass = 1'b0; `uvm_error("SCB_RF_WE", "rf_we must be 1") end
        if (
            r_item.rf_srcsel !== 3'd0) begin check_pass = 1'b0;
            `uvm_error(
                "SCB_RF_SRCSEL",
                $sformatf(
                    "rf_srcsel expected=0 actual=%0d",
                    r_item.rf_srcsel
                )
            )
        end
        if (
            r_item.alu_result !== expected_result) begin check_pass = 1'b0;
            `uvm_error(
                "SCB_ALU",
                $sformatf(
                    "alu_result expected=%08h actual=%08h",
                    expected_result,
                    r_item.alu_result
                )
            )
        end
        if (
            r_item.wb_muxout !== expected_result) begin check_pass = 1'b0;
            `uvm_error(
                "SCB_WB",
                $sformatf(
                    "wb_muxout expected=%08h actual=%08h",
                    expected_result,
                    r_item.wb_muxout
                )
            )
        end
        if (r_item.rd == 5'd0)
            expected_rd_data = 32'd0;
        else
            expected_rd_data = expected_result;
        if (
            r_item.rd_data !== expected_rd_data) begin check_pass = 1'b0;
            `uvm_error(
                "SCB_RD",
                $sformatf(
                    "rd=x%0d expected=%08h actual=%08h",
                    r_item.rd,
                    expected_rd_data,
                    r_item.rd_data
                )
            )
        end
        if (check_pass) begin
            pass_cnt++;
            if (is_rtype(r_item.instr)) begin
                `uvm_info(
                    "SCB",
                    $sformatf(
                        "[%0d] PASS | R-TYPE %s | code=%08h | funct7=%07b rs2=x%0d rs1=x%0d funct3=%03b rd=x%0d opcode=%07b | rs1_data=%08h rs2_data=%08h | alu_control=%04b alu_result=%08h rd_data=%08h",
                        scb_cnt,
                        instr_name(r_item.instr),
                        r_item.instr_code,
                        r_item.instr_code[31:25],
                        r_item.rs2,
                        r_item.rs1,
                        r_item.instr_code[14:12],
                        r_item.rd,
                        r_item.instr_code[6:0],
                        r_item.rs1_data,
                        r_item.rs2_data,
                        r_item.alu_control,
                        r_item.alu_result,
                        r_item.rd_data
                    ),
                    UVM_HIGH
                )
            end
            else if (is_shift_itype(r_item.instr)) begin
                `uvm_info(
                    "SCB",
                    $sformatf(
                        "[%0d] PASS | I-TYPE %s | code=%08h | imm[11:5]=%07b shamt=%0d rs1=x%0d funct3=%03b rd=x%0d opcode=%07b | rs1_data=%08h | alu_control=%04b alu_result=%08h rd_data=%08h",
                        scb_cnt,
                        instr_name(r_item.instr),
                        r_item.instr_code,
                        r_item.instr_code[31:25],
                        r_item.shamt,
                        r_item.rs1,
                        r_item.instr_code[14:12],
                        r_item.rd,
                        r_item.instr_code[6:0],
                        r_item.rs1_data,
                        r_item.alu_control,
                        r_item.alu_result,
                        r_item.rd_data
                    ),
                    UVM_HIGH
                )
            end
            else begin
                `uvm_info(
                    "SCB",
                    $sformatf(
                        "[%0d] PASS | I-TYPE %s | code=%08h | imm[11:0]=%03h rs1=x%0d funct3=%03b rd=x%0d opcode=%07b | rs1_data=%08h imm_extend=%08h | alu_control=%04b alu_result=%08h rd_data=%08h",
                        scb_cnt,
                        instr_name(r_item.instr),
                        r_item.instr_code,
                        r_item.imm12,
                        r_item.rs1,
                        r_item.instr_code[14:12],
                        r_item.rd,
                        r_item.instr_code[6:0],
                        r_item.rs1_data,
                        r_item.imm_extend,
                        r_item.alu_control,
                        r_item.alu_result,
                        r_item.rd_data
                    ),
                    UVM_HIGH
                )
            end
        end
        else begin
            fail_cnt++;
        end
    endfunction
    virtual function void report_phase(uvm_phase phase);
        super.report_phase(phase);
        `uvm_info(
            "SCB",
            "*************** SCOREBOARD RESULT ***************",
            UVM_NONE
        )
        `uvm_info(
            "SCB",
            $sformatf(
                "PASS = %0d",
                pass_cnt
            ),
            UVM_NONE
        )
        `uvm_info(
            "SCB",
            $sformatf(
                "FAIL = %0d",
                fail_cnt
            ),
            UVM_NONE
        )
        `uvm_info(
            "SCB",
            "****************************************",
            UVM_NONE
        )
    endfunction
endclass

class rv32i_coverage extends uvm_subscriber #(rv32i_seq_item);
    `uvm_component_utils(rv32i_coverage)
    rv32i_seq_item r_item;
    logic [4:0] r_shift_amount;
    logic [4:0] i_shift_amount;
    covergroup rv32i_cg;
        option.per_instance = 1;
        cp_rtype:
        coverpoint r_item.instr
        iff (is_rtype(r_item.instr)) {
            bins ADD  = {RTYPE_ADD};
            bins SUB  = {RTYPE_SUB};
            bins SLL  = {RTYPE_SLL};
            bins SLT  = {RTYPE_SLT};
            bins SLTU = {RTYPE_SLTU};
            bins XOR  = {RTYPE_XOR};
            bins SRL  = {RTYPE_SRL};
            bins SRA  = {RTYPE_SRA};
            bins OR   = {RTYPE_OR};
            bins AND  = {RTYPE_AND};
        }
        cp_itype:
        coverpoint r_item.instr
        iff (is_itype(r_item.instr)) {
            bins ADDI  = {ITYPE_ADDI};
            bins SLLI  = {ITYPE_SLLI};
            bins SLTI  = {ITYPE_SLTI};
            bins SLTIU = {ITYPE_SLTIU};
            bins XORI  = {ITYPE_XORI};
            bins SRLI  = {ITYPE_SRLI};
            bins SRAI  = {ITYPE_SRAI};
            bins ORI   = {ITYPE_ORI};
            bins ANDI  = {ITYPE_ANDI};
        }
        cp_rtype_rs1:
        coverpoint r_item.rs1
        iff (is_rtype(r_item.instr)) {
            bins x0 = {0};
            bins regs[] = {[1:31]};
        }
        cp_rtype_rs2:
        coverpoint r_item.rs2
        iff (is_rtype(r_item.instr)) {
            bins x0 = {0};
            bins regs[] = {[1:31]};
        }
        cp_rtype_rd:
        coverpoint r_item.rd
        iff (is_rtype(r_item.instr)) {
            bins x0 = {0};
            bins regs[] = {[1:31]};
        }
        cp_itype_rs1:
        coverpoint r_item.rs1
        iff (is_itype(r_item.instr)) {
            bins x0 = {0};
            bins regs[] = {[1:31]};
        }
        cp_itype_rd:
        coverpoint r_item.rd
        iff (is_itype(r_item.instr)) {
            bins x0 = {0};
            bins regs[] = {[1:31]};
        }
        cross_rtype_rs1:
        cross cp_rtype, cp_rtype_rs1;
        cross_rtype_rs2:
        cross cp_rtype, cp_rtype_rs2;
        cross_rtype_operation:
        cross cp_rtype, cp_rtype_rs1, cp_rtype_rs2;
        cross_rtype_rd:
        cross cp_rtype, cp_rtype_rd;
        cross_itype_rs1:
        cross cp_itype, cp_itype_rs1;
        cross_itype_rd:
        cross cp_itype, cp_itype_rd;
        cp_itype_imm:
        coverpoint r_item.imm12
        iff (
            (r_item.instr == ITYPE_ADDI)  ||
            (r_item.instr == ITYPE_SLTI)  ||
            (r_item.instr == ITYPE_SLTIU) ||
            (r_item.instr == ITYPE_XORI)  ||
            (r_item.instr == ITYPE_ORI)   ||
            (r_item.instr == ITYPE_ANDI)
        ) {
            bins zero     = {12'h000};
            bins positive = {[12'h001:12'h7FF]};
            bins negative = {[12'h800:12'hFFF]};
        }
        cp_rtype_shift_instr:
        coverpoint r_item.instr
        iff ((r_item.instr == RTYPE_SLL) || (r_item.instr == RTYPE_SRL) || (r_item.instr == RTYPE_SRA)) {
            bins SLL = {RTYPE_SLL};
            bins SRL = {RTYPE_SRL};
            bins SRA = {RTYPE_SRA};
        }
        cp_rtype_shift_amount:
        coverpoint r_shift_amount
        iff ((r_item.instr == RTYPE_SLL) || (r_item.instr == RTYPE_SRL) || (r_item.instr == RTYPE_SRA)) {
            bins amount[] = {[0:31]};
        }
        cross_rtype_shift:
        cross cp_rtype_shift_instr, cp_rtype_shift_amount;
        cp_itype_shift_instr:
        coverpoint r_item.instr
        iff ((r_item.instr == ITYPE_SLLI) || (r_item.instr == ITYPE_SRLI) || (r_item.instr == ITYPE_SRAI)) {
            bins SLLI = {ITYPE_SLLI};
            bins SRLI = {ITYPE_SRLI};
            bins SRAI = {ITYPE_SRAI};
        }
        cp_itype_shift_amount:
        coverpoint i_shift_amount
        iff ((r_item.instr == ITYPE_SLLI) || (r_item.instr == ITYPE_SRLI) || (r_item.instr == ITYPE_SRAI)) {
            bins amount[] = {[0:31]};
        }
        cross_itype_shift:
        cross cp_itype_shift_instr, cp_itype_shift_amount;
    endgroup
    function new(string name = "rv32i_cov", uvm_component c = null);
        super.new(name, c);
        rv32i_cg = new();
    endfunction
    virtual function void write(rv32i_seq_item t);
        r_item = t;
        r_shift_amount = r_item.rs2_data[4:0];
        i_shift_amount = r_item.shamt;
        rv32i_cg.sample();
    endfunction
    virtual function void report_phase(uvm_phase phase);
        super.report_phase(phase);
        `uvm_info(
            "COV",
            "*************** COVERAGE RESULT ***************",
            UVM_NONE
        )
        `uvm_info(
            "COV",
            $sformatf(
                "Overall = %.2f%%",
                rv32i_cg.get_coverage()
            ),
            UVM_NONE
        )
        `uvm_info(
            "COV",
            "**************** R-TYPE ****************",
            UVM_NONE
        )
        `uvm_info(
            "COV",
            $sformatf(
                "R-Type = %.2f%%",
                rv32i_cg.cp_rtype.get_coverage()
            ),
            UVM_NONE
        )
        `uvm_info(
            "COV",
            $sformatf(
                "R-Type rs1 = %.2f%%",
                rv32i_cg.cross_rtype_rs1.get_coverage()
            ),
            UVM_NONE
        )
        `uvm_info(
            "COV",
            $sformatf(
                "R-Type rs2 = %.2f%%",
                rv32i_cg.cross_rtype_rs2.get_coverage()
            ),
            UVM_NONE
        )
        `uvm_info(
            "COV",
            $sformatf(
                "R-Type Operation = %.2f%%",
                rv32i_cg.cross_rtype_operation.get_coverage()
            ),
            UVM_NONE
        )
        `uvm_info(
            "COV",
            $sformatf(
                "R-Type rd = %.2f%%",
                rv32i_cg.cross_rtype_rd.get_coverage()
            ),
            UVM_NONE
        )
        `uvm_info(
            "COV",
            $sformatf(
                "R-Type Shift = %.2f%%",
                rv32i_cg.cross_rtype_shift.get_coverage()
            ),
            UVM_NONE
        )
        `uvm_info(
            "COV",
            "**************** I-TYPE ****************",
            UVM_NONE
        )
        `uvm_info(
            "COV",
            $sformatf(
                "I-Type = %.2f%%",
                rv32i_cg.cp_itype.get_coverage()
            ),
            UVM_NONE
        )
        `uvm_info(
            "COV",
            $sformatf(
                "I-Type rs1 = %.2f%%",
                rv32i_cg.cross_itype_rs1.get_coverage()
            ),
            UVM_NONE
        )
        `uvm_info(
            "COV",
            $sformatf(
                "I-Type rd = %.2f%%",
                rv32i_cg.cross_itype_rd.get_coverage()
            ),
            UVM_NONE
        )
        `uvm_info(
            "COV",
            $sformatf(
                "I-Type Immediate = %.2f%%",
                rv32i_cg.cp_itype_imm.get_coverage()
            ),
            UVM_NONE
        )
        `uvm_info(
            "COV",
            $sformatf(
                "I-Type Shift = %.2f%%",
                rv32i_cg.cross_itype_shift.get_coverage()
            ),
            UVM_NONE
        )
        `uvm_info(
            "COV",
            "****************************************",
            UVM_NONE
        )
    endfunction
endclass

class rv32i_environment extends uvm_env;
    `uvm_component_utils(rv32i_environment)
    rv32i_agent rv32i_agt;
    rv32i_scoreboard rv32i_scb;
    rv32i_coverage rv32i_cov;
    function new(string name = "rv32i_env", uvm_component p = null);
        super.new(name, p);
    endfunction
    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        rv32i_agt = rv32i_agent::type_id::create("AGT", this);
        rv32i_scb = rv32i_scoreboard::type_id::create("SCB", this);
        rv32i_cov = rv32i_coverage::type_id::create("COV", this);
    endfunction
    virtual function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        rv32i_agt.rv32i_mon.send.connect(rv32i_scb.recv);
        rv32i_agt.rv32i_mon.send.connect(rv32i_cov.analysis_export);
    endfunction
endclass

class rv32i_test extends uvm_test;
    `uvm_component_utils(rv32i_test)
    rv32i_sequence rv32i_seq;
    rv32i_environment rv32i_env;
    function new(string name = "rv32i_test", uvm_component c = null);
        super.new(name, c);
    endfunction
    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        rv32i_seq = rv32i_sequence::type_id::create("SEQ");
        rv32i_env = rv32i_environment::type_id::create("ENV", this);
    endfunction
    virtual task run_phase(uvm_phase phase);
        super.run_phase(phase);
        phase.raise_objection(this);
        rv32i_seq.start(rv32i_env.rv32i_agt.rv32i_sqr);
        #20;
        phase.drop_objection(this);
    endtask
endclass

module tb_rv32i_uvm;
    logic clk = 0;
    logic [31:0] instr_addr;
    logic [31:0] bus_addr;
    logic [31:0] bus_wdata;
    logic bus_we;
    logic transfer;
    logic [2:0] itype;
    always #5 clk = ~clk;
    rv32i_if r_if(clk);
    rv32i_cpu dut (
        .clk        (clk),
        .rst_n      (r_if.rst_n),
        .ready      (1'b0),
        .instr_code (r_if.instr_code),
        .bus_rdata  (32'd0),
        .instr_addr (instr_addr),
        .bus_addr   (bus_addr),
        .bus_wdata  (bus_wdata),
        .bus_we     (bus_we),
        .transfer   (transfer),
        .itype      (itype)
    );
    assign r_if.c_state = dut.U_CONTROL_UNIT.c_state;
    assign r_if.rf_rd1 = dut.U_DATAPATH.rf_rd1;
    assign r_if.rf_rd2 = dut.U_DATAPATH.rf_rd2;
    assign r_if.imm_extend = dut.U_DATAPATH.imm_extend;
    assign r_if.dec2exe_rs1 = dut.U_DATAPATH.dec2exe_rs1;
    assign r_if.dec2exe_rs2 = dut.U_DATAPATH.dec2exe_rs2;
    assign r_if.dec2exe_imm = dut.U_DATAPATH.dec2exe_imm;
    assign r_if.alusrc_muxout = dut.U_DATAPATH.alusrc_muxout;
    assign r_if.rf_we = dut.rf_we;
    assign r_if.alusrc_sel = dut.alusrc_sel;
    assign r_if.rf_srcsel = dut.rf_srcsel;
    assign r_if.alu_control = dut.alu_control;
    assign r_if.alu_result = dut.U_DATAPATH.alu_result;
    assign r_if.wb_muxout = dut.U_DATAPATH.wb_muxout;
    always_comb begin
        if (
            r_if.instr_code[11:7] == 5'd0) r_if.rd_data = 32'd0;
        else
            r_if.rd_data = dut.U_DATAPATH.U_REG_FILE.ram_file[r_if.instr_code[11:7]];
    end
    initial begin
        $fsdbDumpfile("wave.fsdb");
        $fsdbDumpvars(0, tb_rv32i_uvm);
    end
    initial begin
        r_if.rst_n = 1'b0;
        repeat (3) @(posedge clk);
        #1;
        r_if.rst_n = 1'b1;
    end
    initial begin
        uvm_config_db#(virtual rv32i_if)::set(null, "*", "r_if", r_if);
        run_test("rv32i_test");
    end
endmodule