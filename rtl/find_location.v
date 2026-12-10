///find location
module find_location(
    input clk,
    input srst_n,                                      
    input sram_rdata,
    input [4:0] state,
    input [2:0] number_of_qrcode,
    output reg [11:0] sram_raddr,
    output reg [11:0] start_addr_of_leftup,
    output reg [1:0] rotation_type,
    output reg find_position_ok,
    output reg no_more_qrcode
       
);
localparam IDLE = 3'd0,SCANNING = 3'd1, LEFTUP = 3'd2, RIGHT = 3'd3, DOWN = 3'd4, ALIGN = 3'd5, ALIGN_2 = 3'd6;

reg [2:0] state_find, state_find_next;
//reg [5:0] row, row_next, column, column_next;
reg check_0, check_1,check_0_next, check_1_next;
reg [1:0]rotation_type_next;
reg [11:0] counter, counter_next;
reg [11:0] start_addr_of_leftup_next;
reg [11:0] sram_raddr_next;

// big square
wire [14:0] pattern;
assign pattern[0]  = 1;
assign pattern[1]  = 1;
assign pattern[2]  = 1;
assign pattern[3]  = 1;
assign pattern[4]  = 1;

assign pattern[5]  = 1;
assign pattern[6]  = 0;
assign pattern[7]  = 0;
assign pattern[8]  = 0;
assign pattern[9]  = 0;

assign pattern[10] = 1;
assign pattern[11] = 0;
assign pattern[12] = 1;      
assign pattern[13] = 1;
assign pattern[14] = 1;
//small squre
wire [14:0] small_pattern;
assign small_pattern[0]  = 1;
assign small_pattern[1]  = 1;
assign small_pattern[2]  = 1;
assign small_pattern[3]  = 1;
assign small_pattern[4]  = 1;

assign small_pattern[5]  = 1;
assign small_pattern[6] = 0;
assign small_pattern[7] = 0;
assign small_pattern[8] = 0;      
assign small_pattern[9] = 1; 

assign small_pattern[10] = 1; 
assign small_pattern[11] = 0; 
assign small_pattern[12] = 1; 
assign small_pattern[13] = 0; 
assign small_pattern[14] = 1; 
///////////

always @(posedge clk) begin
    if(~srst_n) begin
        state_find <= IDLE;
        counter <= 0;
        sram_raddr <= 0;
        //row <= 0;
        //column <= 0;
        start_addr_of_leftup <= 0;
        check_0 <= 0;
        check_1 <= 0;
        rotation_type <= 0;

    end else begin
        state_find <= state_find_next;
        counter <= counter_next;
        sram_raddr <= sram_raddr_next;
        //row <= row_next;
        //column <= column_next;
        start_addr_of_leftup <= start_addr_of_leftup_next;
        check_0 <= check_0_next;
        check_1 <= check_1_next;
        rotation_type <= rotation_type_next;

    end
end


always @* begin
    case(state_find)
        IDLE: begin //state0
            no_more_qrcode = 0;
            find_position_ok = 0;
            check_0_next = check_0;  
            check_1_next = check_1;
            if(number_of_qrcode == 0) begin
                sram_raddr_next = 0;
            end else begin
                sram_raddr_next = start_addr_of_leftup + 1;
            end
            counter_next = 0;
            start_addr_of_leftup_next = start_addr_of_leftup;
            rotation_type_next = rotation_type;

            if(state != 1) begin
                state_find_next = IDLE;
            end else begin
                state_find_next = SCANNING;
            end
        end
        SCANNING: begin   //state 1
            find_position_ok = 0;
            check_0_next = 0;  
            check_1_next = 0;
            
            rotation_type_next = 0;
            if(sram_raddr <= 64 * 41) begin
                no_more_qrcode = 0;
                if(counter > 1 && sram_rdata == 1) begin
                    state_find_next = LEFTUP;
                    counter_next = 0;
                    start_addr_of_leftup_next = sram_raddr - 2;
                    sram_raddr_next = sram_raddr -2;
                end else begin
                    state_find_next = SCANNING;
                    counter_next = counter + 1;
                    start_addr_of_leftup_next = 0;
                    sram_raddr_next = sram_raddr + 1;
                end
            end else begin
                state_find_next = IDLE;
                no_more_qrcode = 1;
                sram_raddr_next = 0;
                start_addr_of_leftup_next = 0;
                counter_next = 0;
            end
        end
        LEFTUP: begin //state2
            no_more_qrcode = 0;
            find_position_ok = 0;
            start_addr_of_leftup_next = start_addr_of_leftup;
            check_0_next = 0;  
            check_1_next = 0;
            rotation_type_next = 0;

            if(counter > 1) begin
                if(sram_rdata == pattern[counter-2]) begin
                    if(counter == 4 || counter == 9) begin  //switch line
                        sram_raddr_next = sram_raddr + 60;
                        counter_next = counter + 1;
                        state_find_next = LEFTUP;
                    end else if(counter == 16) begin        // success
                        sram_raddr_next = start_addr_of_leftup + 18;
                        counter_next = 0;
                        state_find_next = RIGHT;                  
                    end else begin                          //continue 
                        sram_raddr_next = sram_raddr + 1;
                        counter_next = counter + 1;
                        state_find_next = LEFTUP;
                    end 
                end else begin                              //failure
                        sram_raddr_next = start_addr_of_leftup + 1;
                        counter_next = 0;
                        state_find_next = SCANNING;
                end         
            end else begin
                sram_raddr_next = sram_raddr + 1;
                counter_next = counter + 1;
                state_find_next = LEFTUP;
            end                               
        end
        RIGHT: begin //state3
            no_more_qrcode = 0;
            find_position_ok = 0;
            start_addr_of_leftup_next = start_addr_of_leftup;
            check_1_next = 0;
            rotation_type_next = 0;

            if(counter > 1) begin
                if(sram_rdata == pattern[counter-2]) begin
                    if(counter == 4 || counter == 9) begin  //switch line
                        sram_raddr_next = sram_raddr + 60;
                        counter_next = counter + 1;
                        state_find_next = RIGHT;
                        check_0_next = 0;  
                    end else if(counter == 16) begin        // success
                        sram_raddr_next = start_addr_of_leftup + 64 * 18;
                        counter_next = 0;
                        state_find_next = DOWN;          
                        check_0_next = 1;        
                    end else begin                          //continue 
                        sram_raddr_next = sram_raddr + 1;
                        counter_next = counter + 1;
                        state_find_next = RIGHT;
                        check_0_next = 0;  
                    end 
                end else begin                              //failure
                    sram_raddr_next = start_addr_of_leftup + 64 * 18;
                    counter_next = 0;
                    state_find_next = DOWN;
                    check_0_next = 0;   
                end 
            end else begin
                sram_raddr_next = sram_raddr + 1;
                counter_next = counter + 1;
                state_find_next = RIGHT;
                check_0_next = 0;  
            end
        end
        DOWN: begin  //state4
            no_more_qrcode = 0;
            find_position_ok = 0;
            start_addr_of_leftup_next = start_addr_of_leftup;
            check_0_next = check_0;
            rotation_type_next = 0;

            if(counter > 1) begin
                if(sram_rdata == pattern[counter-2]) begin
                    if(counter == 4 || counter == 9) begin  //switch line
                        sram_raddr_next = sram_raddr + 60;
                        counter_next = counter + 1;
                        state_find_next = DOWN;
                        check_1_next = 0;  
                    end else if(counter == 16) begin        // success (check_1 = 1)
                        counter_next = 0;         
                        check_1_next = 1; 
                        if(check_0) begin
                            sram_raddr_next = start_addr_of_leftup + 16*64 + 16; //check_0 = 1; check_1 = 1 ==> type0
                            state_find_next = ALIGN;
                        end else begin
                            if(sram_raddr % 64 > 55) begin
                                sram_raddr_next = start_addr_of_leftup + 64*4 - 14;
                                state_find_next = ALIGN_2;
                            end else begin
                                sram_raddr_next = start_addr_of_leftup + 4*64 + 16; //check_0 = 0; check_1 = 1 ==> type1 or 2
                                state_find_next = ALIGN;
                            end
                        end
                    end else begin                          //continue 
                        sram_raddr_next = sram_raddr + 1;
                        counter_next = counter + 1;
                        state_find_next = DOWN;
                        check_1_next = 0;  
                    end 
                end else begin                              //fail
                    counter_next = 0;
                    check_1_next = 0;   
                    if(check_0) begin                       // check0 = 1 ; check1 = 0 ==> type3
                        sram_raddr_next = start_addr_of_leftup + 16*64 + 4; 
                        state_find_next = ALIGN;
                    end else begin                          // check0 = 0 ; check1 = 0
                        sram_raddr_next = start_addr_of_leftup + 1;
                        state_find_next = SCANNING;
                    end                        
                end 
            end else begin
                sram_raddr_next = sram_raddr + 1;
                counter_next = counter + 1;
                state_find_next = DOWN;
                check_1_next = 0;  
                
            end
        end
        ALIGN: begin //state5
            no_more_qrcode = 0;
           start_addr_of_leftup_next = start_addr_of_leftup;
           check_0_next = check_0;
           check_1_next = check_1;
            if(counter > 1) begin
                if(sram_rdata == small_pattern[counter-2]) begin
                    if(counter == 4 || counter == 9) begin  //switch line
                        sram_raddr_next = sram_raddr + 60;
                        counter_next = counter + 1;
                        state_find_next = ALIGN;
                        find_position_ok = 0;
                        rotation_type_next = rotation_type;
                    end else if(counter == 16) begin        //success
                        counter_next = 0;         
                        sram_raddr_next = 0;
                        state_find_next = IDLE;
                        if(check_0 && check_1) begin
                            rotation_type_next = 0;
                        end else if (check_0 && ~check_1) begin
                            rotation_type_next = 3;
                        end else begin
                            rotation_type_next = 1;    
                        end
                        find_position_ok = 1;
                    end else begin                          //continue 
                        sram_raddr_next = sram_raddr + 1;
                        counter_next = counter + 1;
                        state_find_next = ALIGN;
                        find_position_ok = 0;
                        rotation_type_next = rotation_type;
                    end 
                end else begin                              //fail
                    counter_next = 0;
                    find_position_ok = 0;
                    if(check_0 == 0 && check_1 == 1) begin
                        sram_raddr_next = start_addr_of_leftup + 64*4 - 14;
                        state_find_next = ALIGN_2;
                    end else begin
                        sram_raddr_next = start_addr_of_leftup + 1;
                        state_find_next = SCANNING;
                    end     
                    rotation_type_next = rotation_type;
                end                   
            end else begin
                sram_raddr_next = sram_raddr + 1;
                counter_next = counter + 1;
                state_find_next = ALIGN;
                find_position_ok = 0;
                rotation_type_next = rotation_type;
            end            
        end
        ALIGN_2: begin
            no_more_qrcode = 0;
           start_addr_of_leftup_next = start_addr_of_leftup;
           check_0_next = check_0;
           check_1_next = check_1;
            if(counter > 1) begin
                if(sram_rdata == small_pattern[counter-2]) begin
                    if(counter == 4 || counter == 9) begin  //switch line
                        sram_raddr_next = sram_raddr + 60;
                        counter_next = counter + 1;
                        state_find_next = ALIGN_2;
                        find_position_ok = 0;
                        rotation_type_next = rotation_type;
                    end else if(counter == 16) begin        //success
                        counter_next = 0;         
                        sram_raddr_next = 0;
                        state_find_next = IDLE;
                        rotation_type_next = 2;
                        find_position_ok = 1;
                    end else begin                          //continue 
                        sram_raddr_next = sram_raddr + 1;
                        counter_next = counter + 1;
                        state_find_next = ALIGN_2;
                        find_position_ok = 0;
                        rotation_type_next = rotation_type;
                    end 
                end else begin                              //fail
                    counter_next = 0;
                    sram_raddr_next = start_addr_of_leftup + 1;
                    state_find_next = SCANNING;
                    find_position_ok = 0;
                    rotation_type_next = rotation_type;
                    end                        
            end else begin
                sram_raddr_next = sram_raddr + 1;
                counter_next = counter + 1;
                state_find_next = ALIGN_2;
                find_position_ok = 0;
                rotation_type_next = rotation_type;

            end                       
        end
        default: begin
            no_more_qrcode = 0;
            state_find_next = IDLE;
            sram_raddr_next = 0;
            counter_next = 0;
            check_0_next = 0;  
            check_1_next = 0;
            check_1_next = 0;
            start_addr_of_leftup_next = start_addr_of_leftup;       
            rotation_type_next = rotation_type;
            find_position_ok = 0;
        end
    endcase
end

endmodule
