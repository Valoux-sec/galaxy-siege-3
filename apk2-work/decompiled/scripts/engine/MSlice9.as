package engine
{
   import engine.system.MT;
   import flash.display3D.Context3D;
   import flash.display3D.IndexBuffer3D;
   import flash.display3D.VertexBuffer3D;
   
   public class MSlice9 extends MDisplayObjectContainer
   {
      
      public static var buffer:Vector.<Number>;
      
      protected static var sprite_slice9_const:Vector.<Number>;
      
      private static var context:*;
      
      protected static var bg_indexBuffer:*;
      
      public static var bufsAllocated:int = 0;
      
      private static var allSlices:Array = [];
      
      private static var bufs:Array = [];
      
      private var v_buffer:*;
      
      public var animation:int;
      
      public var frame:int;
      
      private var currentAnim:Vector.<MTexture>;
      
      private var currentPic:MTexture;
      
      private var _c_anim:int;
      
      private var _c_frame:int;
      
      private var c_sx:Number;
      
      private var c_sy:Number;
      
      public function MSlice9()
      {
         super();
         allSlices.push(this);
         if(!sprite_slice9_const)
         {
            buffer = new Vector.<Number>(64,true);
            sprite_slice9_const = new Vector.<Number>(8,true);
            buffer[0] = -1;
            buffer[1] = -1;
            buffer[2] = 0;
            buffer[3] = 0;
            buffer[5] = -1;
            buffer[6] = 0.25;
            buffer[7] = 0;
            buffer[9] = -1;
            buffer[10] = 0.75;
            buffer[11] = 0;
            buffer[12] = 1;
            buffer[13] = -1;
            buffer[14] = 1;
            buffer[15] = 0;
            buffer[16] = -1;
            buffer[18] = 0;
            buffer[19] = 0.25;
            buffer[22] = 0.25;
            buffer[23] = 0.25;
            buffer[26] = 0.75;
            buffer[27] = 0.25;
            buffer[28] = 1;
            buffer[30] = 1;
            buffer[31] = 0.25;
            buffer[32] = -1;
            buffer[34] = 0;
            buffer[35] = 0.75;
            buffer[38] = 0.25;
            buffer[39] = 0.75;
            buffer[42] = 0.75;
            buffer[43] = 0.75;
            buffer[44] = 1;
            buffer[46] = 1;
            buffer[47] = 0.75;
            buffer[48] = -1;
            buffer[49] = 1;
            buffer[50] = 0;
            buffer[51] = 1;
            buffer[53] = 1;
            buffer[54] = 0.25;
            buffer[55] = 1;
            buffer[57] = 1;
            buffer[58] = 0.75;
            buffer[59] = 1;
            buffer[60] = 1;
            buffer[61] = 1;
            buffer[62] = 1;
            buffer[63] = 1;
         }
      }
      
      internal static function initContext() : void
      {
         var _loc1_:Vector.<uint> = undefined;
         if(true || MEngine.hardware)
         {
            context = Context.context;
            bg_indexBuffer = Context.createIndexBuffer(54);
            _loc1_ = new Vector.<uint>(54,true);
            _loc1_[0] = 4;
            _loc1_[1] = 1;
            _loc1_[2] = 0;
            _loc1_[3] = 1;
            _loc1_[4] = 4;
            _loc1_[5] = 5;
            _loc1_[6] = 5;
            _loc1_[7] = 2;
            _loc1_[8] = 1;
            _loc1_[9] = 2;
            _loc1_[10] = 5;
            _loc1_[11] = 6;
            _loc1_[12] = 6;
            _loc1_[13] = 3;
            _loc1_[14] = 2;
            _loc1_[15] = 3;
            _loc1_[16] = 6;
            _loc1_[17] = 7;
            _loc1_[18] = _loc1_[0] + 4;
            _loc1_[19] = _loc1_[1] + 4;
            _loc1_[20] = _loc1_[2] + 4;
            _loc1_[21] = _loc1_[3] + 4;
            _loc1_[22] = _loc1_[4] + 4;
            _loc1_[23] = _loc1_[5] + 4;
            _loc1_[24] = _loc1_[6] + 4;
            _loc1_[25] = _loc1_[7] + 4;
            _loc1_[26] = _loc1_[8] + 4;
            _loc1_[27] = _loc1_[9] + 4;
            _loc1_[28] = _loc1_[10] + 4;
            _loc1_[29] = _loc1_[11] + 4;
            _loc1_[30] = _loc1_[12] + 4;
            _loc1_[31] = _loc1_[13] + 4;
            _loc1_[32] = _loc1_[14] + 4;
            _loc1_[33] = _loc1_[15] + 4;
            _loc1_[34] = _loc1_[16] + 4;
            _loc1_[35] = _loc1_[17] + 4;
            _loc1_[36] = _loc1_[0] + 8;
            _loc1_[37] = _loc1_[1] + 8;
            _loc1_[38] = _loc1_[2] + 8;
            _loc1_[39] = _loc1_[3] + 8;
            _loc1_[40] = _loc1_[4] + 8;
            _loc1_[41] = _loc1_[5] + 8;
            _loc1_[42] = _loc1_[6] + 8;
            _loc1_[43] = _loc1_[7] + 8;
            _loc1_[44] = _loc1_[8] + 8;
            _loc1_[45] = _loc1_[9] + 8;
            _loc1_[46] = _loc1_[10] + 8;
            _loc1_[47] = _loc1_[11] + 8;
            _loc1_[48] = _loc1_[12] + 8;
            _loc1_[49] = _loc1_[13] + 8;
            _loc1_[50] = _loc1_[14] + 8;
            _loc1_[51] = _loc1_[15] + 8;
            _loc1_[52] = _loc1_[16] + 8;
            _loc1_[53] = _loc1_[17] + 8;
            bg_indexBuffer.uploadFromVector(_loc1_,0,54);
            allBuffsDisposed();
         }
      }
      
      public static function allBuffsDisposed() : void
      {
         bufs.length = 0;
         for each(var _loc1_:MSlice9 in allSlices)
         {
            _loc1_.v_buffer = null;
         }
      }
      
      public static function onSceneHide() : void
      {
         if(true || MEngine.hardware)
         {
            for each(var _loc1_:MSlice9 in allSlices)
            {
               if(_loc1_.v_buffer)
               {
                  bufs.push(_loc1_.v_buffer);
                  _loc1_.v_buffer = null;
               }
            }
         }
      }
      
      public function onAdd() : void
      {
      }
      
      override internal function newPreConstruction() : void
      {
         super.newPreConstruction();
         animation = 0;
         frame = 0;
         _c_anim = -1;
         _c_frame = -1;
      }
      
      override public function recalcGlobals() : void
      {
         super.recalcGlobals();
         if(_c_anim != animation)
         {
            _c_frame = -1;
            _c_anim = animation;
            currentAnim = MT.getAnim(animation);
            c_sx = -102.10202;
         }
         if(_c_frame != frame)
         {
            if(currentAnim)
            {
               _c_frame = frame;
               if(frame > currentAnim.length)
               {
                  currentPic = currentAnim[currentAnim.length - 1];
               }
               else
               {
                  currentPic = currentAnim[frame];
               }
            }
         }
         if(currentPic)
         {
            w_Global = scaleX * currentPic.textureW;
            h_Global = scaleY * currentPic.textureH;
         }
         else
         {
            w_Global = 0;
            h_Global = 0;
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
                  v_buffer = Context.createVertexBuffer(16,4);
                  (v_buffer as VertexBuffer3D).uploadFromVector(buffer,0,16);
               }
               updateView();
            }
         }
         else
         {
            updateView();
         }
      }
      
      public function updateView() : void
      {
         var _loc1_:Number = NaN;
         var _loc2_:Number = NaN;
         c_sx = scaleX;
         c_sy = scaleY;
         if(true || MEngine.hardware)
         {
            _loc1_ = 1 - 0.5 / scaleX;
            _loc2_ = 1 - 0.5 / scaleY;
            buffer[4] = -_loc1_;
            buffer[8] = _loc1_;
            buffer[17] = -_loc2_;
            buffer[20] = -_loc1_;
            buffer[21] = -_loc2_;
            buffer[24] = _loc1_;
            buffer[25] = -_loc2_;
            buffer[29] = -_loc2_;
            buffer[33] = _loc2_;
            buffer[36] = -_loc1_;
            buffer[37] = _loc2_;
            buffer[40] = _loc1_;
            buffer[41] = _loc2_;
            buffer[45] = _loc2_;
            buffer[52] = -_loc1_;
            buffer[56] = _loc1_;
            (v_buffer as VertexBuffer3D).uploadFromVector(buffer,0,16);
         }
      }
      
      private function renderHardware() : void
      {
         var _loc1_:Context3D = context as Context3D;
         if(Context.currentPROGRAMM != 12)
         {
            MSprite.setSpriteProgramm();
         }
         if(!v_buffer)
         {
            checkBuffersAndUpdateView();
         }
         if(midX === 0)
         {
            if(midY === 0)
            {
               sprite_slice9_const[0] = x_Global;
               sprite_slice9_const[1] = y_Global;
            }
            else
            {
               sprite_slice9_const[0] = x_Global - sin_Global * midY;
               sprite_slice9_const[1] = y_Global + cos_Global * midY;
            }
         }
         else if(midY === 0)
         {
            sprite_slice9_const[0] = x_Global + cos_Global * midX;
            sprite_slice9_const[1] = y_Global + sin_Global * midX;
         }
         else
         {
            sprite_slice9_const[0] = x_Global + (cos_Global * midX - sin_Global * midY);
            sprite_slice9_const[1] = y_Global + (sin_Global * midX + cos_Global * midY);
         }
         sprite_slice9_const[2] = w_Global;
         sprite_slice9_const[3] = h_Global;
         sprite_slice9_const[4] = sin_Global;
         sprite_slice9_const[5] = cos_Global;
         sprite_slice9_const[6] = alpha_Global;
         Context.currentVB = -1;
         _loc1_.setVertexBufferAt(0,v_buffer,0,"float2");
         _loc1_.setVertexBufferAt(1,v_buffer,2,"float2");
         _loc1_.setProgramConstantsFromVector("vertex",24,sprite_slice9_const);
         _loc1_.setTextureAt(0,currentPic.t);
         _loc1_.drawTriangles(bg_indexBuffer as IndexBuffer3D);
      }
      
      override public function render() : void
      {
         if(outOfScreen())
         {
            return;
         }
         if(c_sx != scaleX || c_sy != scaleY)
         {
            checkBuffersAndUpdateView();
         }
         if(currentPic)
         {
            if(true || MEngine.hardware)
            {
               renderHardware();
            }
            else
            {
               SoftwareR.renderSlice9(currentPic,x_Global,y_Global,r_Global,w_Global,h_Global,alpha_Global);
            }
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

