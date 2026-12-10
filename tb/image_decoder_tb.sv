`timescale 1ns/1ps
module image_decoder_tb;
    logic clk=0, srst_n=0, start=0;
    wire sram_rdata;
    wire [11:0] sram_raddr;
    wire [5:0] loc_x, loc_y;
    wire [7:0] decode_text;
    wire valid, finish;
    logic image [0:4095];
    int first_x,first_y,other_x,other_y;
    integer seen,cycles;
    qrcode_image_decoder dut(.*);
    always #5 clk=!clk;
    assign sram_rdata = image[sram_raddr];

    task automatic check(input string path,input string expected_text,input bit multiple,
                         input int x1,y1,x2,y2);
        begin
            @(negedge clk);
            srst_n=0;
            $readmemb(path,image);
            repeat(3) @(negedge clk);
            srst_n=1;start=1;
            @(negedge clk);
            start=0;
            seen=0;cycles=0;first_x=-1;first_y=-1;other_x=-1;other_y=-1;
            while (finish !== 1'b1 && cycles < 80000) begin
                @(negedge clk);
                cycles++;
                if (valid) begin
                    if (seen >= expected_text.len() || decode_text !== expected_text[seen])
                        $fatal(1,"%s byte %0d: got %h expected %h (at %d,%d)",
                               path,seen,decode_text,expected_text[seen],loc_x,loc_y);
                    if (seen==0) begin first_x=loc_x; first_y=loc_y; end
                    if (multiple && seen==5) begin other_x=loc_x; other_y=loc_y; end
                    if (multiple && seen>=5) begin
                        if (loc_x!==6'(other_x) || loc_y!==6'(other_y))
                            $fatal(1,"%s: second symbol location changed",path);
                    end else if (loc_x!==6'(first_x) || loc_y!==6'(first_y))
                        $fatal(1,"%s: symbol location changed",path);
                    seen++;
                end
            end
            if (finish !== 1'b1 || seen != expected_text.len())
                $fatal(1,"%s: %0d bytes, finish=%b after %d cycles",path,seen,finish,cycles);
            if (first_x!==x1 || first_y!==y1 || other_x!==x2 || other_y!==y2)
                $fatal(1,"%s: coordinates were (%0d,%0d) (%0d,%0d)",path,first_x,first_y,other_x,other_y);
            $display("PASS %s: %0d bytes at (%0d,%0d) (%0d,%0d)",path,seen,first_x,first_y,other_x,other_y);
        end
    endtask

    initial begin
        check("build/frame_0.mem","QR RTL!",0,6,8,-1,-1);
        check("build/frame_1.mem","QR RTL!",0,30,8,-1,-1);
        check("build/frame_2.mem","QR RTL!",0,30,32,-1,-1);
        check("build/frame_3.mem","QR RTL!",0,6,32,-1,-1);
        check("build/frame_multi.mem","ALPHABETA",1,4,5,59,33);
        check("build/frame_blank.mem","",0,-1,-1,-1,-1);
        $display("PASS full-image QR decoder: four orientations, multiple symbols, and blank image");
        $finish;
    end
endmodule
