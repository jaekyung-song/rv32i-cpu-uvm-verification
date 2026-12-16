module apb_bram (
    input  logic        clk,
    input  logic [ 2:0] itype,
    input  logic        PSEL,
    input  logic        PENABLE,
    input  logic [31:0] PADDR,
    input  logic [31:0] PWDATA,
    input  logic        PWRITE,
    output logic        PREADY,
    output logic [31:0] PRDATA
);

    logic [31:0] dmem[0:127];  //word addres
    logic [31:0] read_word;
    logic [7:0]  read_byte;
    logic [15:0] read_half;

    assign PREADY = (PENABLE & PSEL) ? 1'b1 : 1'b0;

    //assign drdata = dmem[daddr[31:2]];-> because always_comb use
    assign read_word = (PREADY) ? dmem[PADDR[31:2]] : 32'hz;
    assign read_byte = read_word >> (8*PADDR[1:0]);
    assign read_half = PADDR[1] ? read_word[31:16] : read_word [15:0];

    // store
    always_ff @(posedge clk) begin
        if (PREADY&&PWRITE) begin
            case (itype)
                // sw word address
                3'b010: dmem[PADDR[31:2]] <= PWDATA;

                // sb byte address
                3'b000:
                case (PADDR[1:0])
                    2'b00: dmem[PADDR[31:2]][7:0]   <= PWDATA[7:0];
                    2'b01: dmem[PADDR[31:2]][15:8]  <= PWDATA[7:0];
                    2'b10: dmem[PADDR[31:2]][23:16] <= PWDATA[7:0];
                    2'b11: dmem[PADDR[31:2]][31:24] <= PWDATA[7:0];
                endcase

                // sh half address
                3'b001:
                if (PADDR[1]) dmem[PADDR[31:2]][31:16] <= PWDATA[15:0];
                else dmem[PADDR[31:2]][15:0] <= PWDATA[15:0];

                default: dmem[PADDR[31:2]] <= dmem[PADDR[31:2]];
            endcase
        end
    end

    //load 
    always_comb begin
        case(itype)
            3'b000:  PRDATA = {{24{read_byte[7]}}, read_byte}; // LB
            3'b001:  PRDATA = {{16{read_half[15]}}, read_half};    // LH
            3'b010:  PRDATA = read_word;                       // LW
            3'b100:  PRDATA = {24'b0,read_byte};               // LBU
            3'b101:  PRDATA = {16'b0,read_half};               // LHU
            default: PRDATA = 32'b0;
        endcase
    end



endmodule