module qr_v2l_payload (
    input  logic clk, rst, start,
    input  logic [2:0] mask,
    input  logic [624:0] symbol,
    output logic [7:0] data,
    output logic valid, busy, done, error
);
    integer row, right_col, lane, col;
    integer count, remaining;
    logic up;
    logic [2:0] active_mask;
    logic [624:0] captured;
    logic [11:0] shift, next_bits;

    function automatic logic reserved(input integer y, x);
        return (y <= 8 && (x <= 8 || x >= 17))
            || (y >= 17 && x <= 8) || y == 6 || x == 6
            || (y >= 16 && y <= 20 && x >= 16 && x <= 20);
    endfunction

    function automatic logic masked(input logic [2:0] id, input integer y, x);
        case (id)
            0: return (y+x)%2 == 0;
            1: return y%2 == 0;
            2: return x%3 == 0;
            3: return (y+x)%3 == 0;
            4: return (y/2+x/3)%2 == 0;
            5: return (y*x)%2+(y*x)%3 == 0;
            6: return ((y*x)%2+(y*x)%3)%2 == 0;
            7: return ((y+x)%2+(y*x)%3)%2 == 0;
        endcase
    endfunction

    assign col = right_col-lane;
    assign next_bits = {shift[10:0], captured[row*25+col] ^ masked(active_mask,row,col)};

    always_ff @(posedge clk) begin
        valid <= 0;
        done <= 0;
        if (rst) begin
            busy <= 0;
            error <= 0;
            data <= 0;
            captured <= '0;
            active_mask <= 0;
            row <= 24;
            right_col <= 24;
            lane <= 0;
            up <= 1;
            count <= 0;
            remaining <= -1;
            shift <= 0;
        end else if (!busy && start) begin
            captured <= symbol;
            active_mask <= mask;
            row <= 24;
            right_col <= 24;
            lane <= 0;
            up <= 1;
            count <= 0;
            remaining <= -1;
            shift <= 0;
            busy <= 1;
            error <= 0;
        end else if (busy) begin
            if (lane == 0) begin
                lane <= 1;
            end else begin
                lane <= 0;
                if ((up && row == 0) || (!up && row == 24)) begin
                    if (right_col == 1) begin
                        busy <= 0;
                        done <= 1;
                        error <= 1;
                    end else begin
                        right_col <= (right_col == 8) ? 5 : right_col-2;
                        up <= !up;
                    end
                end else begin
                    row <= up ? row-1 : row+1;
                end
            end

            if (!reserved(row,col)) begin
                shift <= next_bits;
                count <= count+1;
                if (remaining == -1 && count == 11) begin
                    count <= 0;
                    remaining <= int'(next_bits[7:0]);
                    if (next_bits[11:8] != 4'b0100 || next_bits[7:0] > 32) begin
                        busy <= 0;
                        done <= 1;
                        error <= 1;
                    end else if (next_bits[7:0] == 0) begin
                        busy <= 0;
                        done <= 1;
                    end
                end else if (remaining > 0 && count == 7) begin
                    count <= 0;
                    remaining <= remaining-1;
                    data <= next_bits[7:0];
                    valid <= 1;
                    if (remaining == 1) begin
                        busy <= 0;
                        done <= 1;
                    end
                end
            end
        end
    end
endmodule
