package engine
{
   import engine.system.MT;
   import flash.display3D.Context3D;
   import flash.display3D.IndexBuffer3D;
   import flash.display3D.Program3D;
   import flash.geom.Point;
   
   public class MSprite extends MDisplayObjectContainer
   {
      
      private static var context:*;
      
      private static var program_sprite:*;
      
      private static var program_tint_sprite:*;
      
      protected static var sprite_const:Vector.<Number>;
      
      protected static var tint_const:Vector.<Number>;
      
      internal static var bg_indexBuffer:*;
      
      public static var renderMode:String = "O";
      
      public static var sprite_vs:String = ["mov v0, va1","mov vt0, va0","mov v1, vc25","mul vt0.xy, va0.xy, vc24.zw","mul vt1.xyz, vt0.xxy, vc25.yxx","neg vt1.z, vt1.z","mul vt1.w, vt0.y, vc25.y","add vt0.xy, vt1.xy, vt1.zw","add vt0.xy, vt0.xy, vc24.xy","m44 op, vt0, vc8"].join("\n");
      
      internal static var sprite_fs:String = ["tex ft0, v0.xy, fs0 <2d,clamp," + MEngine.filtring + ">","mul oc.xyzw ft0.xyzw, v1.zzzz"].join("\n");
      
      private static var tint_sprite_fs:String = ["tex ft0, v0.xy, fs0 <2d,clamp," + MEngine.filtring + ">","div ft0.xyz, ft0.xyz, ft0.www","add ft0.xyz, ft0.xyz, fc0.xyz","mul ft0.xyz, ft0.xyz, ft0.www","sat ft0.xyz, ft0.xyz","mul oc.xyzw ft0.xyzw, v1.zzzz"].join("\n");
      
      public var xSpeed:Number;
      
      public var ySpeed:Number;
      
      public var rSpeed:Number;
      
      public var animation:int;
      
      public var frame:int;
      
      public var animSpeed:Number;
      
      public var tintR:Number;
      
      public var tintG:Number;
      
      public var tintB:Number;
      
      public var animCounter:Number;
      
      internal var currentAnim:Vector.<MTexture>;
      
      internal var currentPic:MTexture;
      
      private var _c_anim:int;
      
      private var _c_frame:int;
      
      public function MSprite()
      {
         super();
         if(!sprite_const)
         {
            sprite_const = new Vector.<Number>(8,true);
            tint_const = new Vector.<Number>(4,true);
            tint_const[0] = 1;
            tint_const[1] = 1;
            tint_const[2] = 1;
            tint_const[3] = 1;
         }
      }
      
      public static function setSpriteProgramm() : void
      {
         if(true || MEngine.hardware)
         {
            Context.currentPROGRAMM = 12;
            (context as Context3D).setProgram(program_sprite as Program3D);
         }
      }
      
      public static function setSpriteTintProgramm() : void
      {
         if(true || MEngine.hardware)
         {
            Context.currentPROGRAMM = 15;
            (context as Context3D).setProgram(program_tint_sprite as Program3D);
         }
      }
      
      internal static function initContext() : void
      {
         if(true || MEngine.hardware)
         {
            program_sprite = Context.createProgramm(sprite_vs,sprite_fs);
            program_tint_sprite = Context.createProgramm(sprite_vs,tint_sprite_fs);
            context = Context.context;
            bg_indexBuffer = Context.createIndexBuffer(6);
            bg_indexBuffer.uploadFromVector(Vector.<uint>([2,1,0,1,2,3]),0,6);
         }
      }
      
      public function set tint(param1:Number) : void
      {
         tintR = param1;
         tintG = param1;
         tintB = param1;
      }
      
      public function get tint() : Number
      {
         return tintR;
      }
      
      public function onAdd() : void
      {
      }
      
      override internal function updateInner() : void
      {
         super.updateInner();
         x += xSpeed;
         y += ySpeed;
         r += rSpeed;
         if(r >= 6.283185307179586)
         {
            r -= 6.283185307179586;
         }
         else if(r < 0)
         {
            r += 6.283185307179586;
         }
         if(currentAnim)
         {
            animCounter += animSpeed;
            if(animCounter > 1)
            {
               animCounter -= 1;
               frame = frame + 1;
               if(frame >= currentAnim.length)
               {
                  frame = 0;
               }
            }
            else if(animCounter < 0)
            {
               animCounter += 1;
               frame = frame - 1;
               if(frame < 0)
               {
                  frame = currentAnim.length - 1;
               }
            }
         }
      }
      
      public function setAnimSpeed(param1:Number) : void
      {
         animSpeed = param1;
      }
      
      override internal function newPreConstruction() : void
      {
         super.newPreConstruction();
         xSpeed = 0;
         ySpeed = 0;
         rSpeed = 0;
         tintR = 0;
         tintG = 0;
         tintB = 0;
         animation = 0;
         frame = 0;
         animCounter = 0;
         animSpeed = 0;
         _c_anim = -1;
         _c_frame = -1;
      }
      
      override internal function onSceneShow() : void
      {
         _c_anim = -1;
         _c_frame = -1;
      }
      
      public function retakeCurrentAnimAndPic() : void
      {
         _c_anim = -1;
         _c_frame = -1;
      }
      
      override public function recalcGlobals() : void
      {
         super.recalcGlobals();
         if(_c_anim != animation)
         {
            _c_frame = -1;
            currentPic = null;
            _c_anim = animation;
            currentAnim = MT.getAnim(animation);
            animCounter = 0;
         }
         if(_c_frame != frame)
         {
            if(currentAnim)
            {
               _c_frame = frame;
               if(frame >= currentAnim.length)
               {
                  currentPic = currentAnim[currentAnim.length - 1];
               }
               else
               {
                  currentPic = currentAnim[frame];
               }
            }
            else
            {
               _c_frame = frame;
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
      
      public function getMidpointFromTexture() : void
      {
         var _loc1_:Number = MT.midX[animation];
         if(!isNaN(_loc1_))
         {
            midX = -_loc1_ * scaleX;
            midY = -MT.midY[animation] * scaleY;
         }
      }
      
      public function getTexturePoint(param1:String) : Point
      {
         var _loc2_:Array = null;
         var _loc3_:Vector.<Array> = MT.points[animation];
         if(_loc3_)
         {
            _loc2_ = _loc3_[frame];
            if(_loc2_)
            {
               return _loc2_[param1];
            }
         }
         return null;
      }
      
      private function renderHardware() : void
      {
         var _loc1_:Context3D = context as Context3D;
         if(tintR != 0 || tintG != 0 || tintB != 0)
         {
            if(Context.currentPROGRAMM != 15)
            {
               setSpriteTintProgramm();
            }
            tint_const[0] = tintR;
            tint_const[1] = tintG;
            tint_const[2] = tintB;
            _loc1_.setProgramConstantsFromVector("fragment",0,tint_const);
         }
         else if(Context.currentPROGRAMM != 12)
         {
            setSpriteProgramm();
         }
         if(Context.currentVB != 13)
         {
            Context.set2dBuffers();
         }
         if(midX === 0)
         {
            if(midY === 0)
            {
               sprite_const[0] = x_Global;
               sprite_const[1] = y_Global;
            }
            else
            {
               sprite_const[0] = x_Global - sin_Global * midY;
               sprite_const[1] = y_Global + cos_Global * midY;
            }
         }
         else if(midY === 0)
         {
            sprite_const[0] = x_Global + cos_Global * midX;
            sprite_const[1] = y_Global + sin_Global * midX;
         }
         else
         {
            sprite_const[0] = x_Global + (cos_Global * midX - sin_Global * midY);
            sprite_const[1] = y_Global + (sin_Global * midX + cos_Global * midY);
         }
         sprite_const[2] = w_Global;
         sprite_const[3] = h_Global;
         sprite_const[4] = sin_Global;
         sprite_const[5] = cos_Global;
         sprite_const[6] = alpha_Global;
         _loc1_.setProgramConstantsFromVector("vertex",24,sprite_const);
         _loc1_.setTextureAt(0,currentPic.t);
         _loc1_.drawTriangles(bg_indexBuffer as IndexBuffer3D);
      }
      
      final public function get totalFrames() : int
      {
         if(currentAnim)
         {
            return currentAnim.length;
         }
         return 0;
      }
      
      override public function render() : void
      {
         var _loc1_:Number = NaN;
         var _loc2_:Number = NaN;
         if(outOfScreen())
         {
            return;
         }
         if(currentPic)
         {
            if(true || MEngine.hardware)
            {
               renderHardware();
            }
            else
            {
               SoftwareR.setTint(tintR,tintG,tintB);
               if(midX === 0)
               {
                  if(midY === 0)
                  {
                     _loc1_ = x_Global;
                     _loc2_ = y_Global;
                  }
                  else
                  {
                     _loc1_ = x_Global - sin_Global * midY;
                     _loc2_ = y_Global + cos_Global * midY;
                  }
               }
               else if(midY === 0)
               {
                  _loc1_ = x_Global + cos_Global * midX;
                  _loc2_ = y_Global + sin_Global * midX;
               }
               else
               {
                  _loc1_ = x_Global + (cos_Global * midX - sin_Global * midY);
                  _loc2_ = y_Global + (sin_Global * midX + cos_Global * midY);
               }
               SoftwareR.renderRect(currentPic,_loc1_,_loc2_,r_Global,w_Global * scale_Global,h_Global * scale_Global,alpha_Global);
            }
         }
      }
      
      override public function toString() : String
      {
         return super.toString() + " anim=" + animation + " fr=" + frame;
      }
   }
}

