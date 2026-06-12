

IF NOT InitFlag THEN                                    //InitFlag初始化标志，初始为零
    // 初始化轴状态：禁用轴并停止运动
	MC_Power(Enable := FALSE,                           //轴的初始化配置
             Axis := Axis_0,
             Status => ,
             Busy => ,
             Error => ,
             ErrorID => );								//
	MC_Halt(Execute := TRUE,                            //初始化后执行轴停止指令
            Axis := Axis_0,
            Deceleration := Deceleration,
            CurveType := ,
            Done => ,
            Busy => ,
            CommandAborted => ,
            Error => ,
            ErrorID => );
  
  // 初始化变量
    SystemReady := TRUE;                        //系统准备指令
	SetpositionExcute:=TRUE;        			//上电对其指令
    ErrorCode := ERR_NONE;                      //表示没有错误
    ErrorMessage := '';                         //错误信息的内容
    StationReceived := FALSE;                  //站点接收信号
    IsPositioning := FALSE;  
	StopRequest:=FALSE;
	VelocityExecute := FALSE;
    VelocityBusy := FALSE;//定位中标志
    InitFlag := TRUE;   // 标记初始化完成
	IF AxisError THEN
        ErrorCode := AxisErrorID;
//      ErrorMessage := CONCAT('初始化错误: ', UINT_TO_STRING(AxisErrorID));
        State := 3;  // 直接进入错误状态
    ELSE
        InitFlag := TRUE;  // 标记初始化完成
    END_IF;
END_IF;  

// 轴使能控制（初始化完成后生效）
IF InitFlag THEN
    MC_Power(
        Enable := Enable,                 
        Axis := Axis_0,
        Status => ,
        Busy => ,
        Error => ,
        ErrorID => 
    );
END_IF;

X:=INT_TO_DINT(编码器[0]);
Y:=INT_TO_DINT(编码器[1]);
编码器值:=SHL(X AND 16#ffff, 16) OR ( Y AND 16#ffff);
编码器距离:=DINT_TO_REAL(编码器值)/35000*515;


// 2. 直接取模+负数补正（无需位运算，适合多数PLC）
旋转模式_脉冲位置 := 编码器值 MOD SingleCircle_Pulses;
// 若余数为负，加单圈脉冲数转为正
IF 旋转模式_脉冲位置 < 0 THEN
    旋转模式_脉冲位置 := 旋转模式_脉冲位置 + SingleCircle_Pulses;
END_IF;

// 3. 编码器距离转换（不变）

旋转模式_距离位置 := (编码器距离 + EncoderDistanceOffset) MOD SingleCircle_Distance;
IF 旋转模式_距离位置 < 0 THEN
    旋转模式_距离位置 := 旋转模式_距离位置 + SingleCircle_Distance;
END_IF;


//PLC的脉冲修正指令，如果PLC的脉冲出现错误用来修正的
MC_SetPosition(Execute := SetpositionExcute1,
               Axis := Axis_0,
               Position := 0,
               Mode := ,
               Done => ,
               Busy => ,
               Error => ,
               ErrorID => );




//CurrentPosition:=Axis_0.fActPosition;  //当前位置后续会由编码器提供反馈
//CurrentPosition:=编码器距离;  //当前位置后续会由编码器提供反馈

//50ms周期性检测。收到的信息放入idatabuf

(*CurrentPosition:=旋转模式_距离位置;
RFID_RSSI:=iDataBuf[1];//RFID强度
RFID_CurrentID:=iDataBuf[2];//RFID的表示的站点号
RFID_Triggered:=INT_TO_BOOL(iDataBuf[3]);//通过读取RFID第三位的高低来判断是否读到了标签*)

RFID_RSSI:=1100;//RFID强度
CurrentPosition:=Axis_0.fActPosition; 
RFID_Triggered:=1;//通过读取RFID第三位的高低来判断是否读到了标签
//RFID_CurrentID:=iDataBuf[2];//RFID的表示的站点号


 IF RFID_Triggered THEN     //作为读取标签的标志位，如果读到了标签就可以计算到目标位置和更新新的站点号了
               RFID_TheoreticalPos := (RFID_CurrentID - 1) * StationDistance;  // 标签理论位置
 //            检查编码器位置与RFID理论位置的偏差
               CurrentStation  := RFID_CurrentID;        // 同步站点号
(*            IF ABS(CurrentPosition - RFID_TheoreticalPos) <= PositionTolerance THEN//目前的容差是10mm
 //             CurrentPosition := RFID_TheoreticalPos;   // 校准位置
                CurrentStation  := RFID_CurrentID;        // 同步站点号
                ErrorMessage    := CONCAT('RFID校准成功：', INT_TO_STRING(RFID_CurrentID));
            END_IF;*)
        END_IF;

//3.轴错误检测
CASE State OF
    // 状态0：待机(IDLE)
    0:
        // 待机状态输出设置
        MotorForward := FALSE;     //前进点动信号
        MotorReverse := FALSE;     //后退点动信号
        MotorStop := TRUE;         //停止指示(可以用来作为一个运动提示灯/或者反应到工控机上面)
        IsPositioning := FALSE;    //定位中标志
		HaltExecute := FALSE;      // 急停解除后复位
		Enable := TRUE;            // 待机时使能轴，采用脉冲轴，使能可以通过驱动器上电控制
        // 检测轴错误
        IF AxisError THEN
            ErrorCode := AxisErrorID;
 //           ErrorMessage := CONCAT('轴错误: ', TO_STRING(AxisErrorID));
            State := 3;
           
        END_IF;

        // 接收上位机目标站点（上升沿触发，避免重复接收）   
        IF SetTargetStation AND NOT StationReceived THEN
            // 验证站点号有效性（1~总站点数）
            IF TargetStation >= 1 AND TargetStation <= TotalStations THEN
                // 计算目标站点理论位置，站点之间的间隔是500mm
				
				//不等间距的绝对定位算法
				

// 累加 1 → (TargetStation-1) 的距离，得到目标站点的绝对位置
           TargetStationPos:=0;
		   
			FOR i := 1 TO (TargetStation - 1) DO
					TargetStationPos := TargetStationPos + StationDist[i];
		    END_FOR;
				
				
				
				
				
				//等间距的绝对定位算法
 //               TargetStationPos := (TargetStation - 1) * StationDistance;
                // 获取当前实际位置
          //CurrentPos := CurrentPosition;//该位置理论上是由编码器的反馈提供，目前是PLC发出脉冲计算所得
                
                // 检查是否已在目标站点（考虑位置容差）
                IF ABS(CurrentPosition - TargetStationPos) <= PositionTolerance THEN
                    State := 2; // 切换到已到达状态
                    ErrorMessage := CONCAT('已在目标站点：', INT_TO_STRING(TargetStation));
                   CurrentStation := TargetStation; // 同步站点号
                ELSE
                    // 基于实际位置计算顺时针距离（修正环形溢出）
                    CWDistance := (TargetStationPos - CurrentPosition + TotalLength) MOD TotalLength;
                    // 逆时针距离 = 总长度 - 顺时针距离
                    CCWDistance := TotalLength - CWDistance;

                    // 确定运动方向（最短路径优先）
                    MovementDirection := 0;  // 顺时针（默认）
                    IF CCWDistance < CWDistance THEN
                        MovementDirection := 1;  // 逆时针更短
                    ELSIF CCWDistance = CWDistance THEN
                        MovementDirection := 0;  // 距离相等时默认顺时针
                    END_IF;
                    
                    // 目标位置直接使用目标站点理论位置（与方向无关）
                    TargetPosition := TargetStationPos;
					
//                    TargetPosition := (TargetStation - 1) * StationDistance;  // 修正：第1站为0脉冲
                    State := 1;  // 进入自动运行
                    StationReceived := TRUE;
                    ErrorMessage := '';
                    ErrorCode := ERR_NONE;
                END_IF;
            ELSE
                // 无效站点处理
                State := 3;
                ErrorCode := ERR_INVALID_STATION;
                ErrorMessage := CONCAT('无效站点号：', INT_TO_STRING(TargetStation));
            END_IF;
        END_IF;
      
    // 状态1：运行(MOVING)
    1:
        // 运行状态输出设置
        MotorStop := FALSE;
		Enable := TRUE;
        SetTargetStation:=FALSE;
		StationReceived:=FALSE;
   // 检测轴错误
        IF  AxisError THEN
            ErrorCode := AxisErrorID;
            ErrorMessage := CONCAT('运行中错误: ', INT_TO_STRING(AxisErrorID));
            State := 3;
        END_IF;

		
// 校准与误差修正，目标位置和当前位置的绝对值
 //IF RFID_Triggered THEN     //作为读取标签的标志位
//            RFID_TheoreticalPos := (RFID_CurrentID - 1) * StationDistance;  // 标签理论位置
            // 检查编码器位置与RFID理论位置的偏差
 //           IF ABS(CurrentPosition - RFID_TheoreticalPos) <= CalibrateTolerance THEN
 //           CurrentPosition := RFID_TheoreticalPos;   // 校准位置
   //             CurrentStation  := RFID_CurrentID;        // 同步站点号
     //           ErrorMessage    := CONCAT('RFID校准成功：', INT_TO_STRING(RFID_CurrentID));
//            END_IF;
       // END_IF;
//编码器到位了但是没有检测到RFID标签或者标签信号不满足时，采用通过低速前进不断采集读卡器信号
//if PositionReached AND NOT RFIDValid then 
//END_IF
//TargetReached :=  (Distance <= PositionTolerance) ;


IF NOT IsPositioning AND NOT AxisError THEN 
    IsPositioning := TRUE;
    MoveExecute := TRUE;  // 上升沿触发
    
END_IF;

(*MC_MoveAbsolute(
        Execute := MoveExecute,
        Axis := Axis_0,
        Position := TargetPosition,
        Velocity := MaxSpeed,
        Acceleration := Acceleration,
        Deceleration := Deceleration,
        CurveType := 1,
        Direction := 2,//MovementDirection,
        Done => MoveDone,
        Busy => MoveBusy,
        CommandAborted => ,
        Error => ,
        ErrorID => 
    );*)

IF MoveBusy THEN
    MoveExecute := FALSE;  // 仅复位Execute，不复位IsPositioning
END_IF;




Distance := ABS(TargetPosition - CurrentPosition);




// 通过编码器判断是否接近目标站点
PositionReached := (Distance <= PositionTolerance); 
// 判断RFID标签是否匹配且信号强度足够
RFIDValid := (RFID_CurrentID = TargetStation) AND (RFID_RSSI > 500);
// 最终的目标到达判断
TargetReached := PositionReached AND RFIDValid;   
	


	
IF 	PositionReached THEN
	IsPositioning := FALSE;
	MoveExecute   := FALSE;
  IF  TargetReached THEN
    State:= 2;
    CurrentStation:= TargetStation;
	else 
	IF MovementDirection = 0 THEN  // 原方向为顺时针（0）→ 速度设为正值
            SearchVelocity := SlowSpeed;  // 如200.0（顺时针低速）
        ELSE  // 原方向为逆时针（1）→ 速度设为负值
            SearchVelocity := -SlowSpeed; // 如-200.0（逆时针低速）
        END_IF;
	State:=5;
	END_IF
END_IF

IF 	PositionReached THEN
	IsPositioning := FALSE;
	MoveExecute   := FALSE;
  IF  TargetReached THEN
    State:= 2;
    CurrentStation:= TargetStation;
	else 
	IF MovementDirection = 0 THEN  // 原方向为顺时针（0）→ 速度设为正值
            SearchVelocity := SlowSpeed;  // 如200.0（顺时针低速）
        ELSE  // 原方向为逆时针（1）→ 速度设为负值
            SearchVelocity := -SlowSpeed; // 如-200.0（逆时针低速）
        END_IF;
	State:=5;
	END_IF
END_IF

	
// Halt完成后统一复位状态（优化后）
// 到达目标位置处理：仅负责启动Halt	

    // 状态2：已到达(ARRIVED)
    2:
        // 到达状态输出设置
        MotorForward := FALSE;
        MotorReverse := FALSE;
		StopRequest:=FALSE;
        MotorStop := TRUE;
		IsSearchingflag:=FALSE;
        StationReceived := FALSE; // 重置站点接收标志
        IsPositioning := FALSE;
		TONRExecute:=FALSE;
		TONRRest:=FALSE;
		SetPosExecute:=FALSE;

        // 等待新的目标站点指令（触发后回到待机）
        IF SetTargetStation THEN
            State := 0;
        END_IF;
 
        // 检测轴错误
        IF AxisError THEN
            State := 3;
            ErrorCode := AxisErrorID;
            ErrorMessage := CONCAT('到达后错误: ', INT_TO_STRING(AxisErrorID));
        END_IF;      
       


    // 状态3：错误(ERROR)
    3:
        // 错误状态输出设置
        MotorForward := FALSE;
        MotorReverse := FALSE;
        MotorStop := TRUE;
        IsPositioning := FALSE;
        StationReceived := FALSE;

// 上升沿检测（检测复位请求信号的上升沿）
IF ResetError AND NOT ResetError_Edge THEN
    ResetError_Edge := TRUE;
    ResetTrigger := TRUE;  // 产生触发信号
ELSIF NOT ResetError THEN
    ResetError_Edge := FALSE;  // 当复位请求取消时，清除上升沿标志
END_IF;

// 执行复位指令：当复位开始后（Busy=TRUE），立即清除触发信号
MC_Reset(
    Execute := ResetTrigger,
    Axis := Axis_0,
    Done => MCReset_Done,
    Busy => MCReset_Busy,
    Error => MCReset_Error,
    ErrorID => MCReset_ErrorID
);

// 关键逻辑：当Busy置1后，将触发信号置零
IF MCReset_Busy THEN
    ResetTrigger := FALSE;
END_IF;

// 复位完成处理
IF MCReset_Done THEN
    State := 0;
    ErrorCode := ERR_NONE;
    ErrorMessage := '';
    AxisError := FALSE;
    MCReset_Done := FALSE;  // 清除完成标志
END_IF;

// 复位错误处理
IF MCReset_Error THEN
    ErrorCode := MCReset_ErrorID;
    ErrorMessage := '轴复位失败';
    AxisError := TRUE;
    ResetTrigger := FALSE;  // 出错时也清除触发信号
END_IF;		
		
		
		
		
		4:
    MotorStop := FALSE;
    Enable := TRUE;
	MotorForward := ((ManualForward AND NOT ManualReverse) OR (ManualForward1 AND NOT ManualReverse1)); //按钮前进信号
    // 反向点动：仅当反向按下且正向未按下时
	
    MotorReverse := ((ManualReverse AND NOT ManualForward) or (ManualReverse1 AND NOT ManualForward1));//按钮后退信号
    
    // 点动控制：仅通过JogForward/JogBackward控制，Enable保持TRUE
	JOGEnable:=(MotorForward OR MotorReverse) ;//按钮使能信号
	
	
    MC_Jog(
        Enable :=JOGEnable ,  // 手动模式下持续使能
        Axis := Axis_0,
        JogForward  := MotorForward ,  // 正向点动（排除同时按下）
        JogBackward := MotorReverse ,  // 反向点动（排除同时按下）
        Velocity := MaxSpeed ,
        Acceleration := Acceleration,
        Deceleration := Deceleration,
        CurveType := 0,
        Busy => JogBusy,
        CommandAborted => ,
        Error => AxisError,
        ErrorID => AxisErrorID
    );


        // 手动状态退出逻辑优化
    IF NOT (ManualForward or ManualForward1) or  NOT (ManualReverse OR ManualReverse1) AND State = 4 THEN
    // 等待点动完全停止后再回待机
        IF NOT JogBusy THEN
        State := 0;
        END_IF;
    END_IF;

	
	



 // 状态5：打滑后低速搜索RFID（基于MC_MoveVelocity+VelocityExecute）
 5:
    MotorStop := FALSE;
    Enable := TRUE;
	if not IsSearching and not IsSearchingflag THEN
	
    IsSearching := TRUE;
	IsSearchingflag:=TRUE;
	END_IF

	
    // ② 关键：控制VelocityExecute，仅触发一次速度指令
    // 条件：搜索中 + 速度指令未启动（VelocityBusy=FALSE） + 未检测到RFID
    IF IsSearching AND NOT VelocityBusy 
       AND NOT (RFID_Triggered AND RFID_CurrentID = TargetStation AND RFID_RSSI > 500) THEN
        VelocityExecute := TRUE;  // 上升沿触发速度指令
		IsSearching:=FALSE;
END_IF

    // ③ 调用MC_MoveVelocity：仅通过VelocityExecute控制，避免反复触发
	MC_MoveVelocity(Execute := VelocityExecute,  // 仅由VelocityExecute控制（单次上升沿）,
                    Axis := Axis_0,
                    Velocity := SearchVelocity,
                    Acceleration := Acceleration,
                    Deceleration := Deceleration,
                    CurveType :=1,
                    InVelocity => ,
                    Busy =>VelocityBusy ,
                    CommandAborted => ,
                    Error => ,
                    ErrorID => );
	if VelocityBusy then 
	VelocityExecute:=FALSE;
	END_IF
	

    // ④ 检测到目标RFID：停止速度指令+校准位置（原有逻辑优化）
    IF RFID_Triggered AND (RFID_CurrentID = TargetStation) AND (RFID_RSSI > 500) THEN
    // 1. 第一步：彻底停止MC_MoveVelocity（必须先做）
   
    // 2. 第二步：触发急停（仅调用1次，避免重复）
	
	if NOT StopExecute and NOT StopRequest  THEN	//防止一直调用急停指令

    StopExecute := TRUE;
	END_IF	

    MC_Stop(Execute := StopExecute,
        Axis := Axis_0,
        Deceleration := 200,
        CurveType := ,
        Done => StopDone,
        Busy =>StopBusy ,
        Error => ,
        ErrorID => );

if StopBusy then 
StopRequest:=true ;
StopExecute:=FALSE;
END_IF
	
	

    // 3. 第三步：等待急停完成后，再执行校准和状态切换（关键：等HaltDone置位）
    IF StopDone AND NOT StopBusy  THEN
        // 计算偏移量（同步编码器距离与PLC轴位置）
		StopExecute := FALSE;
        IsSearching := FALSE;
        VelocityExecute := FALSE;
       
        CurrentStation := RFID_CurrentID;
	    
	    SetPosExecute:=TRUE;
		TONRExecute:=TRUE;
    END_IF;
       
	
//	 EncoderDistanceOffset := RFID_TheoreticalPos - (编码器距离 MOD SingleCircle_Distance);
			MC_SetPosition(
            Execute := SetPosExecute ,
            Axis := Axis_0,
            Position := TargetStationPos,
            Mode := 0,
            Done => PositionDone,
            Busy => ,
            Error => ,
            ErrorID => 
        );
		if PositionDone then 
		  SetPosExecute:=FALSE;
		  END_IF

		EncoderDistanceOffset := TargetStationPos - (编码器距离 MOD SingleCircle_Distance);
  if TONRQ THEN
		 State := 2;  // 急停完成后，再切状态
		 
		 TONRRest:=true ;
		 
		 EncoderDistanceOffset := TargetStationPos - (编码器距离 MOD SingleCircle_Distance);
		 
   end_if 
 TONR(IN := TONRExecute,PT := 500,R := TONRRest,Q =>TONRQ ,ET => );	
	
	
	
END_IF;


	6:
	
	 
	MC_SetPosition(Execute := SetpositionExcute,
               Axis := Axis_0,
               Position := 旋转模式_距离位置,
               Mode :=0,
               Done =>SetPositionDone ,
               Busy => SetPositionBusy,
               Error => ,
               ErrorID => );
	IF SetPositionDone and not SetPositionBusy THEN
	       SetpositionExcute:=FALSE;
		   State:=0;
	END_IF




END_CASE;



(*IF ManualStop or ManualStop1 THEN
    State := 0;
	MotorForward := FALSE;
    MotorReverse := FALSE;
    MotorForward1 := FALSE;
    MotorReverse1 := FALSE;
    MotorStop := TRUE;
    StationReceived := FALSE;
    IsPositioning := FALSE;
	MoveExecute   := FALSE;
                            // ... 其他输出复位 ...
    HaltExecute := TRUE;  // 触发急停
	VelocityExecute := FALSE;  // 复位Execute

 MC_Halt(
        Execute := HaltExecute,
        Axis := Axis_0,
        Deceleration := Deceleration,
        CurveType := 0,
        Done => HaltDone,
        Busy => AxisBusy,
        CommandAborted => ,
        Error => AxisError,
        ErrorID => AxisErrorID
    );
ELSE
   MC_Halt(
        Execute := HaltExecute,
        Axis := Axis_0,
        Deceleration := Deceleration,
        CurveType := 0,
        Done => HaltDone,
        Busy => AxisBusy,
        CommandAborted => ,
        Error => AxisError,
        ErrorID => AxisErrorID
    );  // 触发急停

END_IF;
*)
IF ManualStop or ManualStop1 THEN
//    State := 0;
	MotorForward := FALSE;
    MotorReverse := FALSE;
    MotorForward1 := FALSE;
    MotorReverse1 := FALSE;
    MotorStop := TRUE;

	
    StationReceived := FALSE;
    IsPositioning := FALSE;
	MoveExecute   := FALSE;
                            // ... 其他输出复位 ...
(*MC_MoveAbsolute(
        Execute := MoveExecute,
        Axis := Axis_0,
        Position := TargetPosition,
        Velocity := MaxSpeed,
        Acceleration := Acceleration,
        Deceleration := Deceleration,
        CurveType := 1,
        Direction := 2,//MovementDirection,
        Done => MoveDone,
        Busy => MoveBusy,
        CommandAborted => ,
        Error => ,
        ErrorID => 
    );
*)


   motostop:=ManualStop or ManualStop1;
END_IF;
MC_Stop(Execute := motostop,
        Axis := Axis_0,
        Deceleration := 100,
        CurveType := ,
        Done => StopDone1,
        Busy =>StopBusy1,
        Error => ,
        ErrorID => );

IF StopDone1 AND NOT StopBusy1  THEN
        // 计算偏移量（同步编码器距离与PLC轴位置）
		motostop := FALSE;
        State := 0;
    END_IF;






IF (ManualForward OR ManualReverse or ManualForward1 OR ManualReverse1) AND NOT ManualStop  THEN
    State := 4;  // 进入手动运行状态
END_IF	



(*IF (NOT ManualForward AND NOT ManualReverse AND State = 4) OR (NOT ManualForward1 AND NOT ManualReverse1 AND State = 4) THEN
    // 手动操作释放后停止
    MC_Jog(
        Enable := FALSE,
        Axis := Axis_0,
        JogForward := FALSE,
        JogBackward := FALSE,
        Velocity := MaxSpeed,
        Acceleration := Acceleration,
        Deceleration := Deceleration,
        CurveType := 0,
        Busy => JogBusy,
        CommandAborted => ,
        Error => ,
        ErrorID => 
    );
    State := 0;  // 回到待机
END_IF;*)
//
MC_MoveAbsolute(
        Execute := MoveExecute,
        Axis := Axis_0,
        Position := TargetPosition,
        Velocity := MaxSpeed,
        Acceleration := Acceleration,
        Deceleration := Deceleration,
        CurveType := 1,
        Direction := 2,//MovementDirection,
        Done => MoveDone,
        Busy => MoveBusy,
        CommandAborted => ,
        Error => ,
        ErrorID => 
    );

