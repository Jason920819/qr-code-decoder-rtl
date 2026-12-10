// Original student decoder logic, with a portable public interface.
module qrcode_image_decoder (
    input wire clk, srst_n, start, sram_rdata,
    output reg [11:0] sram_raddr,
    output wire [5:0] loc_x, loc_y,
    output wire [7:0] decode_text,
    output reg valid, finish
);

localparam IDLE = 5'd0 , FIND_POSITION = 5'd1,STORE = 5'd2, DEMASK = 5'd3, DECODE = 5'd4,
           READ_TEXT = 5'd5, FINISH = 5'd6;

reg [4:0] state, state_next;
reg [9:0] counter, counter_next;
reg  decode_ok;
wire [11:0] addr1, addr2;
wire read_text_ok, store_ok;
reg [24:0] data_array [0:24];
wire [624:0] data_array_linear;
reg [24:0] demasked_data_array [0:24];
reg [24:0] demasked_data_array_next [0:24];
wire [11:0] start_addr_of_leftup;
//store
reg [11:0] sram_raddr_next;
reg [24:0] data_array_next [0:24];
integer row, col;
integer i,j;
//decode
reg [223:0] decoded_data_array ;         
reg [223:0] decoded_data_array_next;
reg [3:0] decode_counter, decode_counter_next;
//find position
wire find_position_ok;
wire [1:0] rotation_type;
reg [2:0] number_of_qrcode, number_of_qrcode_next;
reg sram_rdata_delay;
wire no_more_qrcode;
reg no_more_qrcode_real;

always @* begin
    if(state == FIND_POSITION) begin
        no_more_qrcode_real = no_more_qrcode;
    end else begin
        no_more_qrcode_real = 0;
    end
end
always @(posedge clk) begin
    if(~srst_n) begin
        sram_rdata_delay <= 0;
        sram_raddr <= 0;
    end else begin
        sram_rdata_delay <= sram_rdata;
        sram_raddr <= sram_raddr_next;
    end
end
//state
always @(posedge clk) begin
    if (~srst_n) begin
        state <= IDLE;
        counter <= 0;
    end else begin
        state <= state_next;
        counter <= counter_next;
    end
end
always @(*) begin
    case(state) 
        IDLE: begin
            valid = 0;
            finish = 0;
            counter_next = 0;
            if(start) begin
                state_next = FIND_POSITION;
            end else begin
                state_next = IDLE;
            end
        end
        FIND_POSITION: begin
            valid = 0;
            finish = 0;
            counter_next = 0;
            if(find_position_ok) begin
                state_next = STORE;
            end else if (no_more_qrcode_real) begin
                state_next = FINISH;
            end else begin
                state_next = FIND_POSITION;
            end            
        end
        STORE: begin
            finish = 0;
            valid = 0;
            if(store_ok) begin
                state_next = DEMASK;
                counter_next = 0;
            end else begin
                state_next = STORE;
                counter_next = counter + 1;
            end
        end
        DEMASK: begin
            finish = 0;
            valid = 0;
            state_next = DECODE;
            counter_next = 0;
        end
        DECODE: begin
            finish = 0;
            valid = 0;
            if(decode_ok) begin
                state_next = READ_TEXT;
                counter_next = 0;
            end else begin
                state_next = DECODE;
                counter_next = counter + 1;
            end
        end
        READ_TEXT: begin
            finish = 0;
            if(read_text_ok) begin
                if(number_of_qrcode == 4) begin
                    state_next = FINISH;
                end else begin
                    state_next = FIND_POSITION;
                end
                counter_next = 0;
                valid = 0;
            end else begin
                state_next = READ_TEXT;
                counter_next = counter + 1;
                valid = 1;
            end
        end
        FINISH: begin
                state_next = IDLE;
                counter_next = 0;
                valid = 0;
                finish = 1;
        end       
        default: begin
                 state_next = IDLE;
                counter_next = 0;
                valid = 0;
                finish = 0;
        end           
    endcase
end
//find_position
find_location find_location(
    .clk(clk),
    .srst_n(srst_n),                                      
    .sram_rdata(sram_rdata_delay),
    .state(state),
    .number_of_qrcode(number_of_qrcode),
    .sram_raddr(addr1),
    .start_addr_of_leftup(start_addr_of_leftup),
    .rotation_type(rotation_type),
    .find_position_ok(find_position_ok),
    .no_more_qrcode(no_more_qrcode)     
);

//store data
store store(
    .clk(clk),
    .srst_n(srst_n),                                      
    .sram_rdata(sram_rdata_delay),  
    .start_addr_of_leftup(start_addr_of_leftup),     
    .loc_y(loc_y),
    .loc_x(loc_x),
    .state(state),
    .counter(counter),
    .rotation_type(rotation_type),
    .sram_raddr(addr2),
    .store_ok(store_ok),
    .data_array(data_array_linear)
);

always @* begin
    if(state == STORE)
        sram_raddr_next = addr2;
    else
        sram_raddr_next = addr1;
end

always @(*) begin
    for (i = 0; i < 25; i = i + 1) begin
        data_array[i] = data_array_linear[i * 25 +: 25];
    end
end

//demask
//demask
reg [24:0] mask [0:24];

always @* begin
    if(state == DEMASK) begin
        case({~data_array[8][2],data_array[8][3],~data_array[8][4]})
            3'b000: begin
                for (i = 0; i < 25; i = i + 1) begin
                    for (j = 0; j < 25; j = j + 1) begin
                        if((i+j) % 2 == 0) begin
                            mask[i][j] = 1; 
                        end else begin
                            mask[i][j] = 0;
                        end
                    end
                end
            end
            3'b001: begin
                for (i = 0; i < 25; i = i + 1) begin
                    for (j = 0; j < 25; j = j + 1) begin
                        if(i% 2 == 0) begin
                            mask[i][j] = 1; 
                        end else begin
                            mask[i][j] = 0;
                        end
                    end
                end
            end
            3'b010: begin
                for (i = 0; i < 25; i = i + 1) begin
                    for (j = 0; j < 25; j = j + 1) begin
                        if(j % 3 == 0) begin
                            mask[i][j] = 1; 
                        end else begin
                            mask[i][j] = 0;
                        end
                    end
                end
            end
            3'b011: begin
                for (i = 0; i < 25; i = i + 1) begin
                    for (j = 0; j < 25; j = j + 1) begin
                        if((i+j) % 3 == 0) begin
                            mask[i][j] = 1; 
                        end else begin
                            mask[i][j] = 0;
                        end
                    end
                end
            end
            3'b100: begin
                for (i = 0; i < 25; i = i + 1) begin
                    for (j = 0; j < 25; j = j + 1) begin
                        if((i/2 + j/3) % 2 == 0) begin
                            mask[i][j] = 1; 
                        end else begin
                            mask[i][j] = 0;
                        end
                    end
                end
            end
            3'b101: begin
                for (i = 0; i < 25; i = i + 1) begin
                    for (j = 0; j < 25; j = j + 1) begin
                        if((((i*j)%2) + ((i*j)%3)) == 0) begin
                            mask[i][j] = 1; 
                        end else begin
                            mask[i][j] = 0;
                        end
                    end
                end
            end
            3'b110: begin
                for (i = 0; i < 25; i = i + 1) begin
                    for (j = 0; j < 25; j = j + 1) begin
                        if(((i*j)%2 + (i*j)%3) % 2 == 0) begin
                            mask[i][j] = 1; 
                        end else begin
                            mask[i][j] = 0;
                        end
                    end
                end
            end
            3'b111: begin
                for (i = 0; i < 25; i = i + 1) begin
                    for (j = 0; j < 25; j = j + 1) begin
                        if(((i*j)%3 + (i+j)%2) % 2 == 0) begin
                            mask[i][j] = 1; 
                        end else begin
                            mask[i][j] = 0;
                        end
                    end
                end
            end
        endcase
    end else begin
    for (i = 0; i < 25; i = i + 1) begin
        for (j = 0; j < 25; j = j + 1) begin
        mask[i][j] = 0;
        end
    end
    end
end


always @(posedge clk) begin
    if(~srst_n) begin
        for (i = 0; i < 25; i = i + 1) begin
            for (j = 0; j < 25; j = j + 1) begin
                demasked_data_array[i][j] <= 0;
            end
        end
    end else begin
        for (i = 0; i < 25; i = i + 1) begin
            for (j = 0; j < 25; j = j + 1) begin
                demasked_data_array[i][j] <= demasked_data_array_next[i][j];
            end
        end
    end
end

always @(*) begin
    if(state == DEMASK) begin
        for (i = 0; i < 25; i = i + 1) begin
            for (j = 0; j < 25; j = j + 1) begin
                demasked_data_array_next[i][j] = data_array[i][j] ^ mask[i][j];
            end
        end
    end else  begin
        for (i = 0; i < 25; i = i + 1) begin
            for (j = 0; j < 25; j = j + 1) begin
                demasked_data_array_next[i][j] = demasked_data_array_next[i][j];
            end
        end 
    end
end
//decode
//decode
always @(posedge clk) begin
    if(~srst_n) begin
        decoded_data_array <= 0;
        decode_counter <= 0;
    end else begin
        decoded_data_array <= decoded_data_array_next;
        decode_counter <= decode_counter_next;
    end
end

always @(*) begin
    if(state == DECODE && counter == 223) begin
        decode_ok = 1;
    end else begin
        decode_ok = 0;
    end
end

always @* begin
    if(state == DECODE) begin
        if(decode_counter == 7) begin
            decode_counter_next = 0;
        end else begin
            decode_counter_next = decode_counter + 1;
        end
    end else begin
        decode_counter_next = 0;
    end
end

always @(*) begin
    for(i=0; i< 224; i=i+1) begin
        decoded_data_array_next[i] = decoded_data_array[i] ;
    end
    if(state == DECODE) begin
        if (counter <= 7) begin //27
            case(decode_counter)
                0:  decoded_data_array_next[counter] = demasked_data_array[12][12];
                1:  decoded_data_array_next[counter] = demasked_data_array[13][11];
                2:  decoded_data_array_next[counter] = demasked_data_array[13][12];
                3:  decoded_data_array_next[counter] = demasked_data_array[14][11];
                4:  decoded_data_array_next[counter] = demasked_data_array[14][12];
                5:  decoded_data_array_next[counter] = demasked_data_array[15][11]; 
                6:  decoded_data_array_next[counter] = demasked_data_array[15][12];
                7:  decoded_data_array_next[counter] = demasked_data_array[16][11];
                default: decoded_data_array_next[counter] = 0;
            endcase
        end else if (counter > 7 && counter <= 15) begin //26
            case(decode_counter)
                0:  decoded_data_array_next[counter] = demasked_data_array[16][12];
                1:  decoded_data_array_next[counter] = demasked_data_array[17][11];
                2:  decoded_data_array_next[counter] = demasked_data_array[17][12];
                3:  decoded_data_array_next[counter] = demasked_data_array[18][11];
                4:  decoded_data_array_next[counter] = demasked_data_array[18][12];
                5:  decoded_data_array_next[counter] = demasked_data_array[19][11]; 
                6:  decoded_data_array_next[counter] = demasked_data_array[19][12];
                7:  decoded_data_array_next[counter] = demasked_data_array[20][11];
                default: decoded_data_array_next[counter] = 0;
            endcase
        end else if (counter > 15 && counter <= 23) begin  //25
            case(decode_counter)
                0:  decoded_data_array_next[counter] = demasked_data_array[20][12];
                1:  decoded_data_array_next[counter] = demasked_data_array[21][11];
                2:  decoded_data_array_next[counter] = demasked_data_array[21][12];
                3:  decoded_data_array_next[counter] = demasked_data_array[22][11];
                4:  decoded_data_array_next[counter] = demasked_data_array[22][12];
                5:  decoded_data_array_next[counter] = demasked_data_array[23][11]; 
                6:  decoded_data_array_next[counter] = demasked_data_array[23][12];
                7:  decoded_data_array_next[counter] = demasked_data_array[24][11];
                default: decoded_data_array_next[counter] = 0;
            endcase
        end else if (counter > 23 && counter <= 31) begin  //24
            case(decode_counter)
                0:  decoded_data_array_next[counter] = demasked_data_array[24][12];
                1:  decoded_data_array_next[counter] = demasked_data_array[24][13];
                2:  decoded_data_array_next[counter] = demasked_data_array[24][14];
                3:  decoded_data_array_next[counter] = demasked_data_array[23][13];
                4:  decoded_data_array_next[counter] = demasked_data_array[23][14];
                5:  decoded_data_array_next[counter] = demasked_data_array[22][13]; 
                6:  decoded_data_array_next[counter] = demasked_data_array[22][14];
                7:  decoded_data_array_next[counter] = demasked_data_array[21][13];
                default: decoded_data_array_next[counter] = 0;
            endcase
        end else if (counter > 31 && counter <= 39) begin  //23
            case(decode_counter)
                0:  decoded_data_array_next[counter] = demasked_data_array[21][14];
                1:  decoded_data_array_next[counter] = demasked_data_array[20][13];
                2:  decoded_data_array_next[counter] = demasked_data_array[20][14];
                3:  decoded_data_array_next[counter] = demasked_data_array[19][13];
                4:  decoded_data_array_next[counter] = demasked_data_array[19][14];
                5:  decoded_data_array_next[counter] = demasked_data_array[18][13]; 
                6:  decoded_data_array_next[counter] = demasked_data_array[18][14];
                7:  decoded_data_array_next[counter] = demasked_data_array[17][13];
                default: decoded_data_array_next[counter] = 0;
            endcase
        end else if (counter > 39 && counter <= 47) begin  //22
            case(decode_counter)
                0:  decoded_data_array_next[counter] = demasked_data_array[17][14];
                1:  decoded_data_array_next[counter] = demasked_data_array[16][13];
                2:  decoded_data_array_next[counter] = demasked_data_array[16][14];
                3:  decoded_data_array_next[counter] = demasked_data_array[15][13];
                4:  decoded_data_array_next[counter] = demasked_data_array[15][14];
                5:  decoded_data_array_next[counter] = demasked_data_array[14][13]; 
                6:  decoded_data_array_next[counter] = demasked_data_array[14][14];
                7:  decoded_data_array_next[counter] = demasked_data_array[13][13];
                default: decoded_data_array_next[counter] = 0;
            endcase
        end else if (counter > 47 && counter <= 55) begin  //21
            case(decode_counter)
                0:  decoded_data_array_next[counter] = demasked_data_array[13][14];
                1:  decoded_data_array_next[counter] = demasked_data_array[12][13];
                2:  decoded_data_array_next[counter] = demasked_data_array[12][14];
                3:  decoded_data_array_next[counter] = demasked_data_array[11][13];
                4:  decoded_data_array_next[counter] = demasked_data_array[11][14];
                5:  decoded_data_array_next[counter] = demasked_data_array[10][13]; 
                6:  decoded_data_array_next[counter] = demasked_data_array[10][14];
                7:  decoded_data_array_next[counter] = demasked_data_array[9][13];
                default: decoded_data_array_next[counter] = 0;
            endcase
        end else if (counter > 55 && counter <= 63) begin  //20
            case(decode_counter)
                0:  decoded_data_array_next[counter] = demasked_data_array[9][14];
                1:  decoded_data_array_next[counter] = demasked_data_array[8][13];
                2:  decoded_data_array_next[counter] = demasked_data_array[8][14];
                3:  decoded_data_array_next[counter] = demasked_data_array[7][13];
                4:  decoded_data_array_next[counter] = demasked_data_array[7][14];
                5:  decoded_data_array_next[counter] = demasked_data_array[5][13]; 
                6:  decoded_data_array_next[counter] = demasked_data_array[5][14];
                7:  decoded_data_array_next[counter] = demasked_data_array[4][13];
                default: decoded_data_array_next[counter] = 0;
            endcase
        end else if (counter > 63 && counter <= 71) begin  //19
            case(decode_counter)
                0:  decoded_data_array_next[counter] = demasked_data_array[4][14];
                1:  decoded_data_array_next[counter] = demasked_data_array[3][13];
                2:  decoded_data_array_next[counter] = demasked_data_array[3][14];
                3:  decoded_data_array_next[counter] = demasked_data_array[2][13];
                4:  decoded_data_array_next[counter] = demasked_data_array[2][14];
                5:  decoded_data_array_next[counter] = demasked_data_array[1][13]; 
                6:  decoded_data_array_next[counter] = demasked_data_array[1][14];
                7:  decoded_data_array_next[counter] = demasked_data_array[0][13];
                default: decoded_data_array_next[counter] = 0;
            endcase
        end else if (counter > 71 && counter <= 79) begin //18
            case(decode_counter)
                0:  decoded_data_array_next[counter] = demasked_data_array[0][14];
                1:  decoded_data_array_next[counter] = demasked_data_array[0][15];
                2:  decoded_data_array_next[counter] = demasked_data_array[0][16];
                3:  decoded_data_array_next[counter] = demasked_data_array[1][15];
                4:  decoded_data_array_next[counter] = demasked_data_array[1][16];
                5:  decoded_data_array_next[counter] = demasked_data_array[2][15]; 
                6:  decoded_data_array_next[counter] = demasked_data_array[2][16];
                7:  decoded_data_array_next[counter] = demasked_data_array[3][15];
                default: decoded_data_array_next[counter] = 0;
            endcase
        end else if (counter > 79 && counter <= 87) begin  //17
            case(decode_counter)
                0:  decoded_data_array_next[counter] = demasked_data_array[3][16];
                1:  decoded_data_array_next[counter] = demasked_data_array[4][15];
                2:  decoded_data_array_next[counter] = demasked_data_array[4][16];
                3:  decoded_data_array_next[counter] = demasked_data_array[5][15];
                4:  decoded_data_array_next[counter] = demasked_data_array[5][16];
                5:  decoded_data_array_next[counter] = demasked_data_array[7][15]; 
                6:  decoded_data_array_next[counter] = demasked_data_array[7][16];
                7:  decoded_data_array_next[counter] = demasked_data_array[8][15];
                default: decoded_data_array_next[counter] = 0;
            endcase
        end else if (counter > 87 && counter <= 95) begin  //16
            case(decode_counter)
                0:  decoded_data_array_next[counter] = demasked_data_array[8][16];
                1:  decoded_data_array_next[counter] = demasked_data_array[9][15];
                2:  decoded_data_array_next[counter] = demasked_data_array[9][16];
                3:  decoded_data_array_next[counter] = demasked_data_array[10][15];
                4:  decoded_data_array_next[counter] = demasked_data_array[10][16];
                5:  decoded_data_array_next[counter] = demasked_data_array[11][15]; 
                6:  decoded_data_array_next[counter] = demasked_data_array[11][16];
                7:  decoded_data_array_next[counter] = demasked_data_array[12][15];
                default: decoded_data_array_next[counter] = 0;
            endcase
        end else if (counter > 95 && counter <= 103) begin  //15
            case(decode_counter)
                0:  decoded_data_array_next[counter] = demasked_data_array[12][16];
                1:  decoded_data_array_next[counter] = demasked_data_array[13][15];
                2:  decoded_data_array_next[counter] = demasked_data_array[13][16];
                3:  decoded_data_array_next[counter] = demasked_data_array[14][15];
                4:  decoded_data_array_next[counter] = demasked_data_array[14][16];
                5:  decoded_data_array_next[counter] = demasked_data_array[15][15]; 
                6:  decoded_data_array_next[counter] = demasked_data_array[15][16];
                7:  decoded_data_array_next[counter] = demasked_data_array[16][15];
                default: decoded_data_array_next[counter] = 0;
            endcase
        end else if (counter > 103 && counter <= 111) begin  //14
            case(decode_counter)
                0:  decoded_data_array_next[counter] = demasked_data_array[17][15];
                1:  decoded_data_array_next[counter] = demasked_data_array[18][15];
                2:  decoded_data_array_next[counter] = demasked_data_array[19][15];
                3:  decoded_data_array_next[counter] = demasked_data_array[20][15];
                4:  decoded_data_array_next[counter] = demasked_data_array[21][15];
                5:  decoded_data_array_next[counter] = demasked_data_array[21][16]; 
                6:  decoded_data_array_next[counter] = demasked_data_array[22][15];
                7:  decoded_data_array_next[counter] = demasked_data_array[22][16];
                default: decoded_data_array_next[counter] = 0;
            endcase
        end else if (counter > 111 && counter <= 119) begin  //13
            case(decode_counter)
                0:  decoded_data_array_next[counter] = demasked_data_array[23][15];
                1:  decoded_data_array_next[counter] = demasked_data_array[23][16];
                2:  decoded_data_array_next[counter] = demasked_data_array[24][15];
                3:  decoded_data_array_next[counter] = demasked_data_array[24][16];
                4:  decoded_data_array_next[counter] = demasked_data_array[24][17];
                5:  decoded_data_array_next[counter] = demasked_data_array[24][18]; 
                6:  decoded_data_array_next[counter] = demasked_data_array[23][17];
                7:  decoded_data_array_next[counter] = demasked_data_array[23][18];
                default: decoded_data_array_next[counter] = 0;
            endcase
        end else if (counter > 119 && counter <= 127) begin  //12
            case(decode_counter)
                0:  decoded_data_array_next[counter] = demasked_data_array[22][17];
                1:  decoded_data_array_next[counter] = demasked_data_array[22][18];
                2:  decoded_data_array_next[counter] = demasked_data_array[21][17];
                3:  decoded_data_array_next[counter] = demasked_data_array[21][18];
                4:  decoded_data_array_next[counter] = demasked_data_array[15][17];
                5:  decoded_data_array_next[counter] = demasked_data_array[15][18]; 
                6:  decoded_data_array_next[counter] = demasked_data_array[14][17];
                7:  decoded_data_array_next[counter] = demasked_data_array[14][18];
                default: decoded_data_array_next[counter] = 0;
            endcase
        end else if (counter > 127 && counter <= 135) begin  //11
            case(decode_counter)
                0:  decoded_data_array_next[counter] = demasked_data_array[13][17];
                1:  decoded_data_array_next[counter] = demasked_data_array[13][18];
                2:  decoded_data_array_next[counter] = demasked_data_array[12][17];
                3:  decoded_data_array_next[counter] = demasked_data_array[12][18];
                4:  decoded_data_array_next[counter] = demasked_data_array[11][17];
                5:  decoded_data_array_next[counter] = demasked_data_array[11][18]; 
                6:  decoded_data_array_next[counter] = demasked_data_array[10][17];
                7:  decoded_data_array_next[counter] = demasked_data_array[10][18];
                default: decoded_data_array_next[counter] = 0;
            endcase
        end else if (counter > 135 && counter <= 143) begin  //10
            case(decode_counter)
                0:  decoded_data_array_next[counter] = demasked_data_array[9][17];
                1:  decoded_data_array_next[counter] = demasked_data_array[9][18];
                2:  decoded_data_array_next[counter] = demasked_data_array[9][19];
                3:  decoded_data_array_next[counter] = demasked_data_array[9][20];
                4:  decoded_data_array_next[counter] = demasked_data_array[10][19];
                5:  decoded_data_array_next[counter] = demasked_data_array[10][20]; 
                6:  decoded_data_array_next[counter] = demasked_data_array[11][19];
                7:  decoded_data_array_next[counter] = demasked_data_array[11][20];
                default: decoded_data_array_next[counter] = 0;
            endcase
        end else if (counter > 143 && counter <= 151) begin  //9
            case(decode_counter)
                0:  decoded_data_array_next[counter] = demasked_data_array[12][19];
                1:  decoded_data_array_next[counter] = demasked_data_array[12][20];
                2:  decoded_data_array_next[counter] = demasked_data_array[13][19];
                3:  decoded_data_array_next[counter] = demasked_data_array[13][20];
                4:  decoded_data_array_next[counter] = demasked_data_array[14][19];
                5:  decoded_data_array_next[counter] = demasked_data_array[14][20]; 
                6:  decoded_data_array_next[counter] = demasked_data_array[15][19];
                7:  decoded_data_array_next[counter] = demasked_data_array[15][20];
                default: decoded_data_array_next[counter] = 0;
            endcase
        end else if (counter > 151 && counter <= 159) begin  //8
            case(decode_counter)
                0:  decoded_data_array_next[counter] = demasked_data_array[21][19];
                1:  decoded_data_array_next[counter] = demasked_data_array[21][20];
                2:  decoded_data_array_next[counter] = demasked_data_array[22][19];
                3:  decoded_data_array_next[counter] = demasked_data_array[22][20];
                4:  decoded_data_array_next[counter] = demasked_data_array[23][19];
                5:  decoded_data_array_next[counter] = demasked_data_array[23][20]; 
                6:  decoded_data_array_next[counter] = demasked_data_array[24][19];
                7:  decoded_data_array_next[counter] = demasked_data_array[24][20];
                default: decoded_data_array_next[counter] = 0;
            endcase
        end else if (counter > 159 && counter <= 167) begin  //7
            case(decode_counter)
                0:  decoded_data_array_next[counter] = demasked_data_array[24][21];
                1:  decoded_data_array_next[counter] = demasked_data_array[24][22];
                2:  decoded_data_array_next[counter] = demasked_data_array[23][21];
                3:  decoded_data_array_next[counter] = demasked_data_array[23][22];
                4:  decoded_data_array_next[counter] = demasked_data_array[22][21];
                5:  decoded_data_array_next[counter] = demasked_data_array[22][22]; 
                6:  decoded_data_array_next[counter] = demasked_data_array[21][21];
                7:  decoded_data_array_next[counter] = demasked_data_array[21][22];
                default: decoded_data_array_next[counter] = 0;
            endcase
        end else if (counter > 167 && counter <= 175) begin  //6
            case(decode_counter)
                0:  decoded_data_array_next[counter] = demasked_data_array[20][21];
                1:  decoded_data_array_next[counter] = demasked_data_array[20][22];
                2:  decoded_data_array_next[counter] = demasked_data_array[19][21];
                3:  decoded_data_array_next[counter] = demasked_data_array[19][22];
                4:  decoded_data_array_next[counter] = demasked_data_array[18][21];
                5:  decoded_data_array_next[counter] = demasked_data_array[18][22]; 
                6:  decoded_data_array_next[counter] = demasked_data_array[17][21];
                7:  decoded_data_array_next[counter] = demasked_data_array[17][22];
                default: decoded_data_array_next[counter] = 0;
            endcase
        end else if (counter > 175 && counter <= 183) begin //5
            case(decode_counter)
                0:  decoded_data_array_next[counter] = demasked_data_array[16][21];
                1:  decoded_data_array_next[counter] = demasked_data_array[16][22];
                2:  decoded_data_array_next[counter] = demasked_data_array[15][21];
                3:  decoded_data_array_next[counter] = demasked_data_array[15][22];
                4:  decoded_data_array_next[counter] = demasked_data_array[14][21];
                5:  decoded_data_array_next[counter] = demasked_data_array[14][22]; 
                6:  decoded_data_array_next[counter] = demasked_data_array[13][21];
                7:  decoded_data_array_next[counter] = demasked_data_array[13][22];
                default: decoded_data_array_next[counter] = 0;
            endcase
        end else if (counter > 183 && counter <= 191) begin //4
            case(decode_counter)
                0:  decoded_data_array_next[counter] = demasked_data_array[12][21];
                1:  decoded_data_array_next[counter] = demasked_data_array[12][22];
                2:  decoded_data_array_next[counter] = demasked_data_array[11][21];
                3:  decoded_data_array_next[counter] = demasked_data_array[11][22];
                4:  decoded_data_array_next[counter] = demasked_data_array[10][21];
                5:  decoded_data_array_next[counter] = demasked_data_array[10][22]; 
                6:  decoded_data_array_next[counter] = demasked_data_array[9][21];
                7:  decoded_data_array_next[counter] = demasked_data_array[9][22];
                default: decoded_data_array_next[counter] = 0;
            endcase
        end else if (counter > 191 && counter <= 199) begin //3
            case(decode_counter)
                0:  decoded_data_array_next[counter] = demasked_data_array[9][23];
                1:  decoded_data_array_next[counter] = demasked_data_array[9][24];
                2:  decoded_data_array_next[counter] = demasked_data_array[10][23];
                3:  decoded_data_array_next[counter] = demasked_data_array[10][24];
                4:  decoded_data_array_next[counter] = demasked_data_array[11][23];
                5:  decoded_data_array_next[counter] = demasked_data_array[11][24]; 
                6:  decoded_data_array_next[counter] = demasked_data_array[12][23];
                7:  decoded_data_array_next[counter] = demasked_data_array[12][24];
                default: decoded_data_array_next[counter] = 0;
            endcase
        end else if (counter > 199 && counter <= 207) begin //2
            case(decode_counter)
                0:  decoded_data_array_next[counter] = demasked_data_array[13][23];
                1:  decoded_data_array_next[counter] = demasked_data_array[13][24];
                2:  decoded_data_array_next[counter] = demasked_data_array[14][23];
                3:  decoded_data_array_next[counter] = demasked_data_array[14][24];
                4:  decoded_data_array_next[counter] = demasked_data_array[15][23];
                5:  decoded_data_array_next[counter] = demasked_data_array[15][24]; 
                6:  decoded_data_array_next[counter] = demasked_data_array[16][23];
                7:  decoded_data_array_next[counter] = demasked_data_array[16][24];
                default: decoded_data_array_next[counter] = 0;
            endcase
        end else if (counter > 207 && counter <= 215) begin //1
            case(decode_counter)
                0:  decoded_data_array_next[counter] = demasked_data_array[17][23];
                1:  decoded_data_array_next[counter] = demasked_data_array[17][24];
                2:  decoded_data_array_next[counter] = demasked_data_array[18][23];
                3:  decoded_data_array_next[counter] = demasked_data_array[18][24];
                4:  decoded_data_array_next[counter] = demasked_data_array[19][23];
                5:  decoded_data_array_next[counter] = demasked_data_array[19][24]; 
                6:  decoded_data_array_next[counter] = demasked_data_array[20][23];
                7:  decoded_data_array_next[counter] = demasked_data_array[20][24];
                default: decoded_data_array_next[counter] = 0;
            endcase
        end else if (counter > 215 && counter <= 223) begin//0
            case(decode_counter)
                0:  decoded_data_array_next[counter] = demasked_data_array[21][23];
                1:  decoded_data_array_next[counter] = demasked_data_array[21][24];
                2:  decoded_data_array_next[counter] = demasked_data_array[22][23];
                3:  decoded_data_array_next[counter] = demasked_data_array[22][24];
                4:  decoded_data_array_next[counter] = demasked_data_array[23][23];
                5:  decoded_data_array_next[counter] = demasked_data_array[23][24]; 
                6:  decoded_data_array_next[counter] = demasked_data_array[24][23];
                7:  decoded_data_array_next[counter] = demasked_data_array[24][24];
                default: decoded_data_array_next[counter] = 0;
            endcase
        end 
    end 
end

read_text read_text(                                    
    .state(state),
    .counter(counter),
    .decoded_data_array(decoded_data_array),
    .read_text_ok(read_text_ok),
    .decode_text(decode_text)
);


// number of qrcode
always @(posedge clk) begin
    if(~srst_n) begin
        number_of_qrcode <= 0;
    end else begin
        number_of_qrcode <= number_of_qrcode_next;
    end
end
always @* begin
    if(state == IDLE) begin
        number_of_qrcode_next = 0;
    end else if (store_ok) begin
        number_of_qrcode_next = number_of_qrcode + 1;
    end else
        number_of_qrcode_next = number_of_qrcode;
end

endmodule