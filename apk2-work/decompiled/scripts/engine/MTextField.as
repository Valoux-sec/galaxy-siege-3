package engine
{
   import engine.system.MLocale;
   import engine.system.text.CharData;
   import engine.system.text.MFont;
   import engine.uk.co.bigroom.utils.ObjectPool;
   import flash.display.Bitmap;
   import flash.display.Sprite;
   import flash.display3D.Context3D;
   import flash.display3D.VertexBuffer3D;
   
   public class MTextField extends MDisplayObject
   {
      
      public static const LEFT:int = 0;
      
      public static const CENTER:int = 1;
      
      public static const RIGHT:int = 2;
      
      private static var context:*;
      
      private static var indexBuffer:Vector.<uint>;
      
      private static var text_const:Vector.<Number>;
      
      private static var i_buffer:*;
      
      public static const MAX_TEXT_LEN:int = 48;
      
      public static var buffer:Vector.<Number>;
      
      private static var program_text:*;
      
      public static var bufsAllocated:int = 0;
      
      private static var tmp:int;
      
      private static var charCount:int;
      
      private static var lineW:Number;
      
      private static var lineStartTriangle:int;
      
      private static var tCharData:CharData;
      
      private static var curV:int;
      
      private static var allTexFields:Array = [];
      
      private static var text_vs:String = ["mov v0, va1","mov vt0, va0","mul vt0.xy, va0.xy, vc24.zw","mul vt1.xyz, vt0.xxy, vc25.yxx","neg vt1.z, vt1.z","mul vt1.w, vt0.y, vc25.y","add vt0.xy, vt1.xy, vt1.zw","add vt0.xy, vt0.xy, vc24.xy","m44 op, vt0, vc8"].join("\n");
      
      private static var text_fs:String = ["tex ft0, v0.xy, fs0 <2d,clamp," + MEngine.filtring + ">","mul ft1, fc0, ft0.x","mul ft2, fc1, ft0.y","mul ft1.xyz, ft1.xyz, fc0.www","mul ft2.xyz, ft2.xyz, fc1.www","add oc, ft1, ft2"].join("\n");
      
      private static var bufs:Array = [];
      
      private var v_buffer:*;
      
      public var fullHeight:Number;
      
      protected var currentText:String;
      
      private var styleConsts:Vector.<Number>;
      
      public var fieldWidth:Number;
      
      protected var needRefresh:Boolean;
      
      private var _align:int;
      
      public var _space:Number = -0.08;
      
      public var borderAlpha:Number;
      
      private var currentFontID:int = -1;
      
      public var currentFont:MFont;
      
      private var sID:String;
      
      protected var trisCount:int;
      
      private var softwareChars:Sprite;
      
      public function MTextField()
      {
         var _loc1_:int = 0;
         super();
         allTexFields.push(this);
         if(!buffer)
         {
            buffer = new Vector.<Number>(768,true);
            _loc1_ = 0;
            while(_loc1_ < buffer.length)
            {
               buffer[_loc1_] = 0;
               _loc1_++;
            }
            text_const = new Vector.<Number>(8,true);
         }
         styleConsts = new Vector.<Number>(8,true);
      }
      
      public static function resetFonts() : void
      {
         var _loc1_:int = 0;
         for each(var _loc2_:MTextField in allTexFields)
         {
            _loc1_ = _loc2_.currentFontID;
            _loc2_.currentFontID = -1;
            _loc2_.font = _loc1_;
         }
      }
      
      internal static function initContext() : void
      {
         var _loc2_:int = 0;
         var _loc1_:int = 0;
         var _loc3_:int = 0;
         if(true || MEngine.hardware)
         {
            context = Context.context;
            indexBuffer = new Vector.<uint>(48 * 6,true);
            _loc2_ = 0;
            _loc1_ = 0;
            _loc3_ = 0;
            while(_loc3_ < 48)
            {
               indexBuffer[_loc2_++] = _loc1_ + 2;
               indexBuffer[_loc2_++] = _loc1_ + 1;
               indexBuffer[_loc2_++] = _loc1_ + 0;
               indexBuffer[_loc2_++] = _loc1_ + 1;
               indexBuffer[_loc2_++] = _loc1_ + 2;
               indexBuffer[_loc2_++] = _loc1_ + 3;
               _loc1_ += 4;
               _loc3_++;
            }
            i_buffer = Context.createIndexBuffer(6 * 48);
            i_buffer.uploadFromVector(indexBuffer,0,indexBuffer.length);
            program_text = Context.createProgramm(text_vs,text_fs);
            allBuffsDisposed();
         }
      }
      
      public static function allBuffsDisposed() : void
      {
         bufs.length = 0;
         for each(var _loc1_:MTextField in allTexFields)
         {
            try
            {
               (_loc1_.v_buffer as VertexBuffer3D).dispose();
            }
            catch(e:Error)
            {
            }
            _loc1_.v_buffer = null;
         }
      }
      
      public static function onSceneHide() : void
      {
         if(true || MEngine.hardware)
         {
            for each(var _loc1_:MTextField in allTexFields)
            {
               _loc1_.freeBuf();
            }
         }
      }
      
      public static function setTextProgramm() : void
      {
         if(true || MEngine.hardware)
         {
            Context.currentPROGRAMM = 14;
            (context as Context3D).setProgram(program_text);
         }
      }
      
      public function get align() : int
      {
         return _align;
      }
      
      public function set align(param1:int) : void
      {
         if(_align != param1)
         {
            _align = param1;
            needRefresh = true;
         }
      }
      
      public function get space() : Number
      {
         return _space;
      }
      
      public function set space(param1:Number) : void
      {
         if(_space != param1)
         {
            _space = param1;
            needRefresh = true;
         }
      }
      
      public function get colR() : Number
      {
         return styleConsts[0];
      }
      
      public function set colR(param1:Number) : void
      {
         styleConsts[0] = param1;
      }
      
      public function get colG() : Number
      {
         return styleConsts[1];
      }
      
      public function set colG(param1:Number) : void
      {
         styleConsts[1] = param1;
      }
      
      public function get colB() : Number
      {
         return styleConsts[2];
      }
      
      public function set colB(param1:Number) : void
      {
         styleConsts[2] = param1;
      }
      
      public function get borderR() : Number
      {
         return styleConsts[4];
      }
      
      public function set borderR(param1:Number) : void
      {
         styleConsts[4] = param1;
      }
      
      public function get borderG() : Number
      {
         return styleConsts[5];
      }
      
      public function set borderG(param1:Number) : void
      {
         styleConsts[5] = param1;
      }
      
      public function get borderB() : Number
      {
         return styleConsts[6];
      }
      
      public function set borderB(param1:Number) : void
      {
         styleConsts[6] = param1;
      }
      
      public function get translatableID() : String
      {
         return sID;
      }
      
      public function set translatableID(param1:String) : void
      {
         setTranslatableText(param1);
      }
      
      public function get font() : int
      {
         return currentFontID;
      }
      
      public function set font(param1:int) : void
      {
         if(currentFontID !== param1)
         {
            if(param1 >= MFont.fonts.length)
            {
               param1 = MFont.fonts.length - 1;
            }
            currentFontID = param1;
            currentFont = MFont.fonts[param1];
            needRefresh = true;
         }
      }
      
      override internal function newPreConstruction() : void
      {
         super.newPreConstruction();
         freeBuf();
         styleConsts[0] = 1;
         styleConsts[1] = 1;
         styleConsts[2] = 1;
         styleConsts[4] = 0;
         styleConsts[5] = 0;
         styleConsts[6] = 0;
         _align = 1;
         currentText = "";
         sID = "";
         borderAlpha = 1;
         scaleX = 48;
         scaleY = 24;
         font = 0;
      }
      
      private function freeBuf() : void
      {
         if(v_buffer)
         {
            bufs.push(v_buffer);
            v_buffer = null;
         }
      }
      
      public function recreate_v_buffer() : void
      {
         if(true || MEngine.hardware)
         {
            if(!v_buffer)
            {
               if(bufs.length > 0)
               {
                  v_buffer = bufs.pop();
               }
               else
               {
                  v_buffer = Context.createVertexBuffer(48 * 4,4);
                  (v_buffer as VertexBuffer3D).uploadFromVector(buffer,0,48 * 4);
               }
               updateView();
            }
         }
         else if(!softwareChars || softwareChars.numChildren === 0)
         {
            updateView();
         }
      }
      
      public function getText() : String
      {
         return currentText;
      }
      
      public function setText(param1:String) : void
      {
         if(currentText != param1)
         {
            currentText = param1;
            needRefresh = true;
         }
      }
      
      public function setTranslatableText(param1:String) : void
      {
         if(sID != param1)
         {
            sID = param1;
            setText(MLocale.g(param1));
         }
      }
      
      override public function render() : void
      {
         if(!visible)
         {
            return;
         }
         if(outOfScreen())
         {
            return;
         }
         if(needRefresh)
         {
            checkBuffersAndUpdateView();
         }
         if(true || MEngine.hardware)
         {
            render3D();
         }
         else if(softwareChars && softwareChars.numChildren > 0)
         {
            SoftwareR.setLetterColorAndSize(styleConsts[0],styleConsts[1],styleConsts[2],alpha_Global,styleConsts[4],styleConsts[5],styleConsts[6],borderAlpha * parent.alpha_Global,scaleX,scaleY);
            SoftwareR.renderText(softwareChars,x_Global,y_Global,cos_Global,sin_Global);
         }
      }
      
      public function updateView() : void
      {
         var _loc1_:int = 0;
         var _loc2_:Number = NaN;
         var _loc3_:Bitmap = null;
         needRefresh = false;
         charCount = trisCount = curV = 0;
         fieldWidth = 0;
         fullHeight = 0;
         if(true || MEngine.hardware)
         {
            if(!currentText)
            {
               return;
            }
            lineStartTriangle = trisCount;
            lineW = 0;
            _loc1_ = 0;
            while(_loc1_ < currentText.length && charCount < 48)
            {
               tmp = currentText.charCodeAt(_loc1_);
               if(tmp === 32)
               {
                  lineW += (currentFont.chars[33].r - currentFont.chars[33].l) * 8;
               }
               else if(tmp === 13 || tmp === 10)
               {
                  alignLine();
                  lineStartTriangle = trisCount;
                  lineW = 0;
               }
               else
               {
                  tCharData = currentFont.chars[tmp];
                  if(tCharData)
                  {
                     buffer[curV++] = lineW;
                     buffer[curV++] = fullHeight - currentFont.height;
                     buffer[curV++] = tCharData.l;
                     buffer[curV++] = tCharData.t;
                     buffer[curV++] = lineW;
                     buffer[curV++] = fullHeight + currentFont.height;
                     buffer[curV++] = tCharData.l;
                     buffer[curV++] = tCharData.b;
                     lineW += (tCharData.r - tCharData.l) * 8;
                     buffer[curV++] = lineW;
                     buffer[curV++] = fullHeight - currentFont.height;
                     buffer[curV++] = tCharData.r;
                     buffer[curV++] = tCharData.t;
                     buffer[curV++] = lineW;
                     buffer[curV++] = fullHeight + currentFont.height;
                     buffer[curV++] = tCharData.r;
                     buffer[curV++] = tCharData.b;
                     lineW += _space;
                     charCount = charCount + 1;
                     trisCount += 2;
                  }
               }
               _loc1_++;
            }
            alignLine();
            (v_buffer as VertexBuffer3D).uploadFromVector(buffer,0,trisCount * 2);
         }
         else
         {
            lineStartTriangle = trisCount / 2;
            lineW = 0;
            if(!softwareChars)
            {
               softwareChars = new Sprite();
            }
            while(softwareChars.numChildren > 0)
            {
               ObjectPool.disposeObject(softwareChars.removeChildAt(0));
            }
            if(!currentText)
            {
               return;
            }
            _loc1_ = 0;
            while(_loc1_ < currentText.length && charCount < 48)
            {
               tmp = currentText.charCodeAt(_loc1_);
               if(tmp === 32)
               {
                  tCharData = currentFont.chars[33];
                  _loc2_ = scaleX / tCharData.bitmapData.height * currentFont.height * 2;
                  _loc2_ = tCharData.bitmapData.width * _loc2_;
                  lineW += _loc2_ * 0.95 + _space * currentFont.height * 64;
               }
               else if(tmp === 13 || tmp === 10)
               {
                  alignLineSoftware();
                  lineStartTriangle = trisCount / 2;
                  lineW = 0;
               }
               else
               {
                  _loc3_ = ObjectPool.getObject(Bitmap);
                  tCharData = currentFont.chars[tmp];
                  if(tCharData)
                  {
                     _loc3_.bitmapData = tCharData.bitmapData;
                     _loc3_.scaleX = scaleX / tCharData.bitmapData.height * currentFont.height * 2;
                     _loc3_.scaleY = scaleY / tCharData.bitmapData.height * currentFont.height * 2;
                     _loc3_.x = lineW;
                     _loc3_.y = fullHeight - _loc3_.height / 2;
                     lineW += _loc3_.width * 0.95 + _space * currentFont.height * 64;
                     charCount = charCount + 1;
                     trisCount += 2;
                     softwareChars.addChild(_loc3_);
                  }
               }
               _loc1_++;
            }
            alignLineSoftware();
         }
         if(true || MEngine.hardware)
         {
            fullHeight *= scaleY;
            fieldWidth *= scaleX;
         }
         if(_align === 0)
         {
            midX = fieldWidth * 0.5;
         }
         else if(_align === 2)
         {
            fieldWidth * -0.5;
         }
         else
         {
            midX = 0;
         }
         midY = fullHeight * 0.5 - scaleY * 0.5;
      }
      
      private function alignLineSoftware() : void
      {
         var _loc3_:Number = NaN;
         var _loc2_:int = 0;
         var _loc1_:Bitmap = null;
         if(softwareChars.numChildren < 1)
         {
            return;
         }
         if(_align != 0)
         {
            _loc3_ = -lineW;
            if(_align != 2)
            {
               _loc3_ /= 2;
            }
            _loc2_ = trisCount / 2 - 1;
            while(_loc2_ >= lineStartTriangle)
            {
               _loc1_ = softwareChars.getChildAt(_loc2_) as Bitmap;
               _loc1_.x += _loc3_;
               _loc2_--;
            }
         }
         fullHeight += (softwareChars.getChildAt(0) as Bitmap).height;
         if(lineW > fieldWidth)
         {
            fieldWidth = lineW;
         }
      }
      
      private function alignLine() : void
      {
         var _loc3_:Number = NaN;
         var _loc1_:Number = NaN;
         var _loc2_:int = 0;
         if(_align != 0)
         {
            lineW -= _space;
            _loc3_ = -lineW;
            if(_align != 2)
            {
               _loc3_ /= 2;
            }
            _loc1_ = curV;
            _loc2_ = trisCount;
            while(_loc2_ > lineStartTriangle)
            {
               curV -= 4;
               buffer[curV] += _loc3_;
               curV -= 4;
               buffer[curV] += _loc3_;
               _loc2_--;
            }
            curV = _loc1_;
         }
         fullHeight += currentFont.height * 2 + _space;
         if(lineW > fieldWidth)
         {
            fieldWidth = lineW;
         }
      }
      
      override public function recalcGlobals() : void
      {
         super.recalcGlobals();
         w_Global = fieldWidth / 2 * scale_Global;
         h_Global = fullHeight / 2 * scale_Global;
      }
      
      private function render3D() : void
      {
         var _loc1_:Context3D = null;
         if(Context.currentPROGRAMM != 14)
         {
            setTextProgramm();
         }
         if(!v_buffer)
         {
            checkBuffersAndUpdateView();
         }
         if(trisCount > 0)
         {
            _loc1_ = context as Context3D;
            text_const[0] = x_Global;
            text_const[1] = y_Global + 0.5;
            text_const[2] = scaleX;
            text_const[3] = scaleY;
            text_const[4] = sin_Global;
            text_const[5] = cos_Global;
            text_const[6] = alpha_Global;
            styleConsts[3] = alpha_Global;
            styleConsts[7] = borderAlpha * parent.alpha_Global;
            _loc1_.setProgramConstantsFromVector("fragment",0,styleConsts);
            _loc1_.setProgramConstantsFromVector("vertex",24,text_const);
            Context.currentVB = -1;
            _loc1_.setTextureAt(0,currentFont.texture.t);
            _loc1_.setVertexBufferAt(0,v_buffer,0,"float2");
            _loc1_.setVertexBufferAt(1,v_buffer,2,"float2");
            _loc1_.drawTriangles(i_buffer,0,trisCount);
         }
      }
      
      public function checkBuffersAndUpdateView() : void
      {
         if(!v_buffer && MEngine.hardware)
         {
            recreate_v_buffer();
         }
         else
         {
            updateView();
         }
      }
   }
}

