`timescale 1ns/1ps
module tb_calculator;
    reg clk=0;
    always #5 clk=~clk;
    reg [15:0] btn=0;
    wire [5:0] digit;
    wire [7:0] segment;
    cal dut(.clk_in(clk),.btn(btn),.sw1(1'b1),.sw2(1'b1),.DIG(digit),.seg(segment));
    // Exercise held matrix keys at the 1 kHz : 50 Hz scan/sample ratio.
    reg scan_sample=0;
    always #100 scan_sample=~scan_sample;
    reg [15:0] keys=0;
    wire [3:0] rows;
    wire [3:0] cols=rows==1 ? keys[3:0] : rows==2 ? keys[7:4] :
                    rows==4 ? keys[11:8] : keys[15:12];
    wire [15:0] scanned_keys;
    button keypad(clk,scan_sample,cols,rows,scanned_keys);
    reg repeat_a=0, repeat_b=0;
    cal matrix(.clk_in(clk),.btn(scanned_keys),.sw1(repeat_a),.sw2(repeat_b),.DIG(),.seg());
    task hold_key;
        input integer index;
        begin
            @(negedge clk); #1; keys=16'b1<<index;
            repeat(80) @(negedge clk); #1; keys=0;
            repeat(80) @(negedge clk); #1;
        end
    endtask

    reg [31:0] frequency=1000;
    wire divided;
    FreDiv divider(.clk(clk),.frequency(frequency),.clk_out(divided));
    reg [18:0] tone_count=8;
    wire tone;
    Buzzercontrol sound(.clk(clk),.buzzer_count(tone_count),.buzzer(tone));
    integer a,b,cases=0;
    reg [3:0] scanned;
    task press;
        input integer key;
        begin
            @(negedge clk);#1;btn=16'b1<<key;
            @(negedge clk);#1;btn=0;
            @(negedge clk);#1;
        end
    endtask
    task number;
        input integer n;
        begin
            if(n>=10)press(n/10);
            press(n%10);
        end
    endtask
    task calculate;
        input integer left,operation,right;
        begin
            press(15);number(left);press(operation);number(right);press(14);
        end
    endtask
    task check_zero;
        begin
            if (dut.result!==0 || dut.res!==0 || dut.minus!==0)
                $fatal(1,"Zero must have no sign or remainder");
            scanned=0;
            repeat(8)begin
                @(negedge clk);#1;
                if (digit===6'b111101)begin
                    if (segment!==0)$fatal(1,"Zero has a minus sign");
                    scanned[0]=1;
                end
                if (digit===6'b011111 && segment===8'h3f)scanned[1]=1;
            end
            if(scanned[1:0]!==2'b11)$fatal(1,"Missing zero display");
        end
    endtask

    initial begin
        #1;
        if(divided!==0 || tone!==0 || dut.result!==0 || dut.res!==0)
            $fatal(1,"Startup contains unknown state");
        // Divider endpoint: 25000 input cycles per half-period for the existing
        // 50 MHz assumption. Place the real counter just before the boundary.
        @(negedge clk);#1;divider.count=24998;
        @(posedge clk);#1;if(divided!==0)$fatal(1,"Divider toggled early");
        @(posedge clk);#1;if(divided!==1)$fatal(1,"Divider endpoint incorrect");
        frequency=0;
        @(posedge clk);#1;if(divided!==0)$fatal(1,"Zero frequency not disabled");
        tone_count=0;
        @(posedge clk);#1;if(tone!==0 || sound.count!==0)$fatal(1,"Tone restart not deterministic");
        hold_key(14);
        if(matrix.state!==0 || matrix.eco!==0)$fatal(1,"Equals entered an empty result");
        hold_key(8);hold_key(14);
        if(matrix.state!==1 || matrix.a!==8 || matrix.eco!==0)$fatal(1,"8= lost the first operand");
        hold_key(10);hold_key(2);hold_key(14);
        if(matrix.result!==10)$fatal(1,"8=+2= must evaluate 8+2");
        hold_key(13);hold_key(14);
        if(matrix.state!==3 || matrix.eco!==0)$fatal(1,"Missing divisor treated as zero");
        hold_key(2);hold_key(14);
        if(matrix.result!==5)$fatal(1,"Chaining after premature equals failed");
        hold_key(15);
        hold_key(9);hold_key(10);hold_key(3);hold_key(4);hold_key(11);
        if(matrix.key2_buf!==0 || matrix.key2_buf2!==0 || matrix.disp_dat4!==0 || matrix.disp_dat5!==0)
            $fatal(1,"Operator replacement retained a digit");
        hold_key(1);hold_key(14);
        if(matrix.b!==1 || matrix.result!==8 || matrix.minus!==0)
            $fatal(1,"9+34-1= must replace +34 with -1");
        hold_key(12);hold_key(3);hold_key(14);
        if(matrix.result!==24)$fatal(1,"Chaining after operator replacement failed");
        // Release between identical digits does not bypass the repeat switches.
        hold_key(15);
        hold_key(1);hold_key(1);hold_key(10);hold_key(2);hold_key(2);hold_key(14);
        if(matrix.result!==3)$fatal(1,"Repeat switches off: 1 1 + 2 2 must enter 1+2");
        hold_key(15);
        hold_key(1);hold_key(2);hold_key(10);hold_key(2);hold_key(3);hold_key(14);
        if(matrix.result!==35)$fatal(1,"Different digits must enter 12+23");
        hold_key(15);repeat_a=1;
        hold_key(8);hold_key(10);hold_key(2);hold_key(14);
        if(matrix.result!==90)$fatal(1,"sw1 alone must repeat only the first operand");
        hold_key(15);repeat_a=0;repeat_b=1;
        hold_key(8);hold_key(10);hold_key(2);hold_key(14);
        if(matrix.result!==30)$fatal(1,"sw2 alone must repeat only the second operand");
        hold_key(15);repeat_a=1;
        hold_key(8);hold_key(10);hold_key(2);hold_key(14);
        if(matrix.result!==110)$fatal(1,"Both switches on: holding 8 and 2 must enter 88+22");
        hold_key(15);repeat_a=0;repeat_b=0;
        for(a=0;a<100;a=a+1)begin
            for(b=1;b<100;b=b+1)begin
                calculate(a,13,b);
                if(dut.result!==a/b || dut.res!==a%b)
                    $fatal(1,"Division %0d/%0d got %0d r%0d",a,b,dut.result,dut.res);
                cases=cases+1;
            end
        end
        calculate(98,13,99);
        repeat(12)@(negedge clk);#1;
        if(dut.h_bit!==9 || dut.l_bit!==8)$fatal(1,"98/99 fractional digits wrong");
        calculate(8,13,0);
        if(dut.result!==0 || dut.res!==0)$fatal(1,"Division by zero produced unknown data");
        press(10);number(2);press(14);
        if(dut.state!==6 || dut.op!==13 || dut.b!==0 || dut.result!==0)
            $fatal(1,"Division by zero allowed chaining");
        scanned=0;
        repeat(8)begin
            @(negedge clk);#1;
            if(digit===6'b111110 && segment===8'h76)scanned[0]=1;
        end
        if(!scanned[0])$fatal(1,"Missing division-by-zero indicator");
        calculate(8,10,2);
        if(dut.result!==10)$fatal(1,"Clear did not release division error");
        press(12);number(3);press(14);
        if(dut.result!==30 || dut.op!==12)$fatal(1,"Mixed chained operator was lost");
        calculate(50,12,40);press(13);number(2);press(14);
        scanned=0;
        repeat(8)begin
            @(negedge clk);#1;
            case(digit)
                6'b111011: if(segment===8'h06)scanned[3]=1;
                6'b110111: if(segment===8'h3f)scanned[2]=1;
                6'b101111: if(segment===8'h3f)scanned[1]=1;
                6'b011111: if(segment===8'h3f)scanned[0]=1;
            endcase
        end
        if(scanned!==4'hf)$fatal(1,"50*40/2 should display 1000");
        calculate(7,13,2);press(12);number(2);press(14);
        if(dut.result!==6)$fatal(1,"Chain must use integer quotient");
        // Both a five-digit integer and 4900.50 exceed the four-digit field.
        for(a=12;a<=13;a=a+1)begin
            calculate(99,12,99);press(a);number(2);press(14);
            scanned=0;
            repeat(8)begin
                @(negedge clk);#1;
                if(digit===6'b011111 && segment===8'h79)scanned[0]=1;
                else if(segment!==0)$fatal(1,"Overflow leaked truncated digits");
            end
            if(!scanned[0])$fatal(1,"Missing range indicator");
            press(10);
            if(dut.state!==6 || dut.op!==a)$fatal(1,"Overflow allowed chaining");
        end
        calculate(2,11,8);
        if(dut.result!==6 || dut.minus!==1)$fatal(1,"Negative subtraction wrong");
        press(12);number(0);press(14);check_zero();
        calculate(2,11,8);press(13);number(7);press(14);
        if(dut.result!==0 || dut.res!==6 || dut.minus!==1)
            $fatal(1,"Negative fraction lost its sign");
        press(12);number(3);press(14);check_zero();
        calculate(2,11,8);press(13);number(7);press(14);
        press(11);number(0);press(14);check_zero();
        calculate(2,11,8);press(12);number(2);press(14);
        if(dut.result!==12 || dut.minus!==1)$fatal(1,"Negative product lost its sign");
        press(15);
        if(dut.result!==0 || dut.res!==0)$fatal(1,"Clear retained arithmetic state");
        $display("PASS: %0d exhaustive two-digit divisions, decimal/zero/chaining/startup checks",cases);
        $finish;
    end
    initial begin #100000000;$fatal(1,"Simulation timeout");end
endmodule
