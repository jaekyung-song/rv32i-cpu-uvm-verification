`timescale 1ns / 1ps

module apb_gpi (
    input  logic        clk,
    input  logic        rst_n,
    input  logic [31:0] PADDR,
    input  logic [31:0] PWDATA,
    input  logic        PWRITE,
    input  logic        PSEL,
    input  logic        PENABLE,
    input  logic [ 7:0] GPI_IN,
    output logic        PREADY,
    output logic [31:0] PRDATA
);
    localparam GPI_CTR_ADDR = 8'h00, GPI_IDR_ADDR = 8'h04;

    logic [7:0] GPI_CTR;  //000h
    logic [7:0] GPI_IDR;  //004h

    assign PREADY = (PENABLE & PSEL) ? 1'b1 : 1'b0;

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            GPI_CTR <= 8'h0;
        end else begin
            if (PREADY && PWRITE) begin
                if (PADDR[7:0] == GPI_CTR_ADDR) GPI_CTR <= PWDATA[7:0];
            end
        end
    end

    assign PRDATA = (PADDR[7:0] == GPI_CTR_ADDR)? {24'h0,GPI_CTR} : (PADDR[7:0] == GPI_IDR_ADDR) ? {24'h0,GPI_IDR} : 32'hx;

    // General purpose input
    genvar i;
    generate
        for (i = 0; i < 8; i++) begin
            assign GPI_IDR[i] = (GPI_CTR[i]) ? GPI_IN[i] : 1'hz;
            //assign GPI_IDR[i] = GPI_CTR[i] ? GPI_IN[i] : 1'bz;
        end
    endgenerate
endmodule

//module APB_GPI (
//    input  logic        clk,
//    input  logic        rst_n,
//    input  logic [31:0] PADDR,
//    input  logic [31:0] PWDATA,
//    input  logic        PWRITE,
//    input  logic        PENABLE,
//    input  logic        PSEL,
//    input  logic [ 7:0] gpi_in,
//    output logic        PREADY,
//    output logic [31:0] PRDATA
//);
//
//    logic [7:0] gpi_data;
//
//    GPI_CTR U_GPI_CTR (
//        .*
//    );
//
//    GPI_IDR U_GPI_IDR (
//        .*
//    );
//
//endmodule
//
//module GPI_CTR (
//    input  logic        clk,
//    input  logic        rst_n,
//    input  logic [31:0] PADDR,
//    input  logic [31:0] PWDATA,
//    input  logic        PWRITE,
//    input  logic        PENABLE,
//    input  logic        PSEL,
//    input  logic [ 7:0] gpi_data,
//    output logic        PREADY,
//    output logic [31:0] PRDATA
//);
//
//    logic [7:0] control_reg;
//     assign PREADY = (PENABLE & PSEL) ? 1'b1 : 1'b0;
//
//    always_ff @(posedge clk) begin
//        if (!rst_n) control_reg <= '0;
//        else if (PREADY&& PWRITE && (PADDR[7:0] == 8'h00))
//            control_reg <= PWDATA[7:0];
//    end
//
//    assign PREADY = PSEL && PENABLE;
//
//    always_comb begin
//        PRDATA = 32'b0;
//
//        if (PSEL && PENABLE && !PWRITE) begin
//            case (PADDR[7:0])
//                8'h00:  PRDATA = {24'b0, control_reg};
//                8'h04:  PRDATA = {24'b0, (gpi_data & control_reg)};
//                default: PRDATA = 32'b0;
//            endcase
//        end
//    end
//
//endmodule
//
//
//// input data reg
//module GPI_IDR (
//    input  logic       clk,
//    input  logic       rst_n,
//    input  logic [7:0] gpi_in,
//    output logic [7:0] gpi_data
//);
//
//    always_ff @(posedge clk) begin
//        if (!rst_n) gpi_data <= '0;
//        else gpi_data <= gpi_in;
//    end
//
//endmodule
//
