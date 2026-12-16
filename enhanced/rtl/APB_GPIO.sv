`timescale 1ns / 1ps

module apb_gpio (
    input  logic        clk,
    input  logic        rst_n,
    input  logic [31:0] PADDR,
    input  logic [31:0] PWDATA,
    input  logic        PWRITE,
    input  logic        PSEL,
    input  logic        PENABLE,
    output logic        PREADY,
    output logic [31:0] PRDATA,
    input  logic [ 3:0] GPIO_IN,
    output logic [ 3:0] GPIO_OUT
);

    localparam GPIO_CTR_ADDR = 8'h00;
    localparam GPIO_ODR_ADDR = 8'h04;
    localparam GPIO_IDR_ADDR = 8'h08;

    logic [3:0] GPIO_CTR;
    logic [3:0] GPIO_ODR;
    wire  [3:0] GPIO_IDR;

    assign PREADY = (PENABLE & PSEL) ? 1'b1 : 1'b0;

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            GPIO_CTR <= 4'h0;
            GPIO_ODR <= 4'h0;
        end else begin
            if (PREADY && PWRITE) begin
                case (PADDR[7:0])
                    GPIO_CTR_ADDR: GPIO_CTR <= PWDATA[3:0];
                    GPIO_ODR_ADDR: GPIO_ODR <= PWDATA[3:0];
                endcase
            end
        end
    end

    assign PRDATA =
    (PADDR[7:0] == GPIO_CTR_ADDR) ? {28'h0, GPIO_CTR} :
    (PADDR[7:0] == GPIO_ODR_ADDR) ? {28'h0, GPIO_ODR} :
    (PADDR[7:0] == GPIO_IDR_ADDR) ? {28'h0, GPIO_IDR} :
                                    32'hx;

    genvar i;

    generate
        for (i = 0; i < 4; i++) begin
            assign GPIO_OUT[i] = GPIO_CTR[i] ? GPIO_ODR[i] : 1'bz;

            assign GPIO_IDR[i] = GPIO_CTR[i] ? 1'bz : GPIO_IN[i];
        end
    endgenerate

endmodule
