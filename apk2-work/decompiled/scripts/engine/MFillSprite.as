package engine
{
   import flash.display3D.Context3D;
   
   public class MFillSprite extends MSprite
   {
      
      private static var program_fill_sprite:*;
      
      private static var context:*;
      
      protected static var sprite_fill_const:Vector.<Number>;
      
      private static var sprite_fill_vs:String = ["mov v0, va1","mul vt0.xy, va1.xy vc26.zw","add v0.xy, vt0.xy, vc26.xy","mov vt0, va0","mov v1, vc25","mul vt0.xy, va0.xy, vc24.zw","mul vt1.xyz, vt0.xxy, vc25.yxx","neg vt1.z, vt1.z","mul vt1.w, vt0.y, vc25.y","add vt0.xy, vt1.xy, vt1.zw","add vt0.xy, vt0.xy, vc24.xy","m44 op, vt0, vc8"].join("\n");
      
      private static var sprite_fill_fs:String = ["tex ft0, v0.xy, fs0 <2d,repeat," + MEngine.filtring + ">","mul oc.xyzw ft0.xyzw, v1.zzzz"].join("\n");
      
      public var x_repeat:Number;
      
      public var y_repeat:Number;
      
      public var x_shift:Number;
      
      public var y_shift:Number;
      
      public var x_shift_speed:Number;
      
      public var y_shift_speed:Number;
      
      public function MFillSprite()
      {
         super();
      }
      
      internal static function initContext() : void
      {
         if(true || MEngine.hardware)
         {
            if(!sprite_fill_const)
            {
               sprite_fill_const = new Vector.<Number>(12,true);
            }
            program_fill_sprite = Context.createProgramm(sprite_fill_vs,sprite_fill_fs);
            context = Context.context;
         }
      }
      
      internal static function setFillSpriteProgramm() : void
      {
         (context as Context3D).setProgram(program_fill_sprite);
         Context.currentPROGRAMM = 16;
      }
      
      override internal function updateInner() : void
      {
         super.updateInner();
         x_shift += x_shift_speed;
         if(x_shift >= 1)
         {
            x_shift -= 1;
         }
         else if(x_shift < 0)
         {
            x_shift += 1;
         }
         y_shift += y_shift_speed;
         if(y_shift >= 1)
         {
            y_shift -= 1;
         }
         else if(y_shift < 0)
         {
            y_shift += 1;
         }
      }
      
      override internal function newPreConstruction() : void
      {
         super.newPreConstruction();
         x_shift = 0;
         y_shift = 0;
         x_repeat = 2;
         y_repeat = 1;
         x_shift_speed = 0.002;
         y_shift_speed = 0;
      }
      
      override public function render() : void
      {
         if(outOfScreen())
         {
            return;
         }
         if(currentPic)
         {
            if(true || MEngine.hardware)
            {
               render3Dfs();
            }
            else
            {
               rendeFillrSoftwareVersion();
            }
         }
      }
      
      protected function rendeFillrSoftwareVersion() : void
      {
         SoftwareR.renderFill(currentPic.b,w_Global,h_Global,x_Global,y_Global,cos_Global,sin_Global,alpha_Global,x_repeat,y_repeat,x_shift,y_shift);
      }
      
      private function render3Dfs() : void
      {
         if(Context.currentPROGRAMM != 16)
         {
            setFillSpriteProgramm();
         }
         if(Context.currentVB != 13)
         {
            Context.set2dBuffers();
         }
         var _loc1_:Context3D = MFillSprite.context as Context3D;
         sprite_fill_const[0] = x_Global;
         sprite_fill_const[1] = y_Global;
         sprite_fill_const[2] = w_Global;
         sprite_fill_const[3] = h_Global;
         sprite_fill_const[4] = sin_Global;
         sprite_fill_const[5] = cos_Global;
         sprite_fill_const[6] = alpha_Global;
         sprite_fill_const[8] = x_shift;
         sprite_fill_const[9] = y_shift;
         sprite_fill_const[10] = x_repeat;
         sprite_fill_const[11] = y_repeat;
         _loc1_.setProgramConstantsFromVector("vertex",24,sprite_fill_const);
         _loc1_.setTextureAt(0,currentPic.t);
         _loc1_.drawTriangles(bg_indexBuffer);
      }
   }
}

