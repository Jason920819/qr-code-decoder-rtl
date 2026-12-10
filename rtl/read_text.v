//read text
module read_text(                                    
    input [4:0] state,
    input [9:0] counter,
    input [223:0] decoded_data_array,
    output reg read_text_ok,
    output reg [7:0] decode_text
    
);
localparam IDLE = 5'd0 , FIND_POSITION = 5'd1,STORE = 5'd2, DEMASK = 5'd3, DECODE = 5'd4,
           READ_TEXT = 5'd5;
           
always @* begin
    if(state == READ_TEXT && counter == {2'b0,decoded_data_array[219:212]})
        read_text_ok = 1;
    else
        read_text_ok = 0;
end

always @(*) begin
    case (counter)
        0: decode_text = decoded_data_array[211:204];
        1: decode_text = decoded_data_array[203:196];
        2: decode_text = decoded_data_array[195:188];
        3: decode_text = decoded_data_array[187:180];
        4: decode_text = decoded_data_array[179:172];
        5: decode_text = decoded_data_array[171:164];
        6: decode_text = decoded_data_array[163:156];
        7: decode_text = decoded_data_array[155:148];
        8: decode_text = decoded_data_array[147:140];
        9: decode_text = decoded_data_array[139:132];
        10: decode_text = decoded_data_array[131:124];
        11: decode_text = decoded_data_array[123:116];
        12: decode_text = decoded_data_array[115:108];
        13: decode_text = decoded_data_array[107:100];
        14: decode_text = decoded_data_array[99:92];
        15: decode_text = decoded_data_array[91:84];
        16: decode_text = decoded_data_array[83:76];
        17: decode_text = decoded_data_array[75:68];
        18: decode_text = decoded_data_array[67:60];
        19: decode_text = decoded_data_array[59:52];
        20: decode_text = decoded_data_array[51:44];
        21: decode_text = decoded_data_array[43:36];
        22: decode_text = decoded_data_array[35:28];
        23: decode_text = decoded_data_array[27:20];
        24: decode_text = decoded_data_array[19:12];
        25: decode_text = decoded_data_array[11:4];
        default: decode_text = 0; 
    endcase
end

endmodule
