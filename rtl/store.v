//store data
module store(
    input clk,
    input srst_n,                                      
    input sram_rdata,       
    input [4:0] state,
    input [9:0] counter,
    input [11:0] start_addr_of_leftup,
    input [1:0] rotation_type,

    output reg [5:0] loc_y,
    output reg [5:0] loc_x,
    output reg [11:0] sram_raddr,
    output reg store_ok,
    output reg [624:0] data_array 
);
localparam STORE = 2;

//reg [24:0] data_array [0:24];
reg [11:0] sram_raddr_next;
reg [624:0] data_array_next;
integer row, col;
integer i,j;

//loc_x, loc_y
always @* begin

        case(rotation_type)
            0: begin
                loc_x = start_addr_of_leftup % 64;
                loc_y = start_addr_of_leftup / 64;
            end
            1: begin
                loc_x = start_addr_of_leftup % 64;
                loc_y = (start_addr_of_leftup / 64) + 24;
            end
            2: begin
                loc_x = (start_addr_of_leftup % 64) + 6;
                loc_y = (start_addr_of_leftup / 64) + 24;
            end
            3: begin
                loc_x = (start_addr_of_leftup % 64) + 24;
                loc_y = (start_addr_of_leftup / 64);
            end
            default: begin
                loc_x = 0;
                loc_y = 0;
            end
        endcase


end

//data_array and sram_raddr
always @(posedge clk) begin
    if (~srst_n) begin
        data_array <= 0;
        sram_raddr <= 0;
    end
    else begin
        data_array <= data_array_next;
        sram_raddr <= sram_raddr_next;
    end
end

always @(*) begin
    if (state == STORE) begin
        case (rotation_type) 
        0: begin
            if (counter == 0) begin
                sram_raddr_next = start_addr_of_leftup;
            end else if (counter % 25 == 0) begin
                sram_raddr_next = sram_raddr + 40;
            end else begin
                sram_raddr_next = sram_raddr + 1;
            end
        end
        1: begin
            if (counter == 0) begin
                sram_raddr_next = 64*loc_y + loc_x;
            end else if (counter % 25 == 0) begin
                sram_raddr_next = sram_raddr + 64*24 + 1;
            end else begin
                sram_raddr_next = sram_raddr - 64;
            end
        end
        2: begin
            if (counter == 0) begin
                sram_raddr_next = 64*loc_y + loc_x;
            end else if (counter % 25 == 0) begin
                sram_raddr_next = sram_raddr - 40;
            end else begin
                sram_raddr_next = sram_raddr - 1;
            end
        end
        3: begin
            if (counter == 0) begin
                sram_raddr_next = 64*loc_y + loc_x;
            end else if (counter % 25 == 0) begin
                sram_raddr_next = sram_raddr - 64*24 - 1;
            end else begin
                sram_raddr_next = sram_raddr + 64;
            end
        end
        default: begin
            sram_raddr_next = sram_raddr;
        end
        endcase 
    end else begin
        sram_raddr_next = sram_raddr;
    end
end

always @(*) begin
    for (i = 0; i < 625; i=i+1) begin
            data_array_next[i] = data_array[i];
    end
    if (state == STORE && counter > 2) begin
        data_array_next[counter - 3] = sram_rdata;
    end
end

always @(*) begin
    if(state == STORE && counter == 627) begin
        store_ok = 1;
    end else begin
        store_ok = 0;
    end
end

endmodule
