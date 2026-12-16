`timescale 1ns / 1ps

module apb_gpo (
    input logic        clk,
    input logic        rst_n,
    input logic [31:0] PADDR,
    input logic [31:0] PWDATA,
    input logic        PWRITE,
    input logic        PSEL,
    input logic        PENABLE,

    output logic        PREADY,
    output logic [31:0] PRDATA,
    output wire  [ 7:0] GPO_OUT
);

    localparam GPO_CTR_ADDR = 8'h00;
    localparam GPO_ODR_ADDR = 8'h04;

    logic [7:0] GPO_CTR;
    logic [7:0] GPO_ODR;

    assign PREADY = (PENABLE & PSEL) ? 1'b1 : 1'b0;

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            GPO_CTR <= 8'h00;
            GPO_ODR <= 8'h00;
        end else begin
            if (PREADY && PWRITE) begin
                case (PADDR[7:0])
                    GPO_CTR_ADDR: GPO_CTR <= PWDATA[7:0];
                    GPO_ODR_ADDR: GPO_ODR <= PWDATA[7:0];
                endcase
            end
        end
    end

    assign PRDATA =
    (PADDR[7:0] == GPO_CTR_ADDR) ? {24'h0, GPO_CTR} :
    (PADDR[7:0] == GPO_ODR_ADDR) ? {24'h0, GPO_ODR} :
                                   32'hx;

    genvar i;

    generate
        for (i = 0; i < 8; i++) begin
            assign GPO_OUT[i] = GPO_CTR[i] ? GPO_ODR[i] : 1'bz;
        end
    endgenerate
    
endmodule


//module APB_GPO (
//    input  logic        clk,
//    input  logic        rst_n,
//    input  logic        PENABLE,
//    input  logic [31:0] PADDR,
//    input  logic [31:0] PWDATA,
//    input  logic        PWRITE,
//    input  logic        PSEL,
//    output logic        PREADY,
//    output logic [31:0] PRDATA,
//    output logic [ 7:0] gpo_out
//);
//
//    logic [7:0] control_reg;
//    logic [7:0] out_data;
//
//    GPO_CTR U_CTR (.*);
//
//    GPO_ODR U_ODR (.*);
//
//
//endmodule
//
//module GPO_CTR (
//    input  logic        clk,
//    input  logic        rst_n,
//    input  logic        PENABLE,
//    input  logic [31:0] PADDR,
//    input  logic [31:0] PWDATA,
//    input  logic        PWRITE,
//    input  logic        PSEL,
//    output logic        PREADY,
//    output logic [31:0] PRDATA,
//    output logic [ 7:0] control_reg,
//    output logic [ 7:0] out_data
//);
//
//
//    assign PREADY = (PENABLE & PSEL) ? 1'b1 : 1'b0;
//
//    always_ff @(posedge clk) begin
//        if (!rst_n) begin
//            control_reg <= 8'd0;
//            out_data    <= 8'd0;
//        end else if (PREADY && PWRITE) begin
//            case (PADDR[7:0])
//                8'h00: control_reg <= PWDATA[7:0];
//                8'h04: out_data <= PWDATA[7:0];
//            endcase
//        end
//    end
//
//    always_comb begin
//        PRDATA = 32'b0;
//
//        if (PREADY && !PWRITE) begin
//            case (PADDR[7:0])
//                8'h00:   PRDATA = {24'b0, control_reg};
//                8'h04:   PRDATA = {24'b0, out_data};
//                default: PRDATA = 32'b0;
//            endcase
//        end
//    end
//
//endmodule
//
//module GPO_ODR (
//    input  logic [7:0] control_reg,
//    input  logic [7:0] out_data,
//    output wire  [7:0] gpo_out
//);
//
//    assign gpo_out = control_reg & out_data;
//
//endmodule
//
