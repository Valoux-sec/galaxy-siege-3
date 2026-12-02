package engine
{
   import engine.com.adobe.utils.AGALMiniAssembler;
   import flash.display3D.Context3D;
   import flash.display3D.Program3D;
   import flash.display3D.VertexBuffer3D;
   import flash.geom.Matrix3D;
   
   public class Context
   {
      
      public static var context:*;
      
      private static var bg_vertexBuffer:*;
      
      public static var projection:Matrix3D;
      
      public static var currentPROGRAMM:int = -1;
      
      public static var currentVB:int = -1;
      
      public static const D_SPRITE_PROGRAMM:int = 12;
      
      public static const D_SPRITE_BUFFER:int = 13;
      
      public static const D_TEXT_PROGRAMM:int = 14;
      
      public static const D_SPRITE_TINT_PROGRAMM:int = 15;
      
      public static const D_FILL_PROGRAMM:int = 16;
      
      public function Context()
      {
         super();
      }
      
      public static function init(param1:*) : void
      {
         var _loc2_:Vector.<Number> = undefined;
         if(true || MEngine.hardware)
         {
            context = param1;
            MSprite.initContext();
            MSlice9.initContext();
            MTextField.initContext();
            MFillSprite.initContext();
            MTile8x8.initContext();
            _loc2_ = Vector.<Number>([-1,-1,0,0,-1,1,0,1,1,-1,1,0,1,1,1,1]);
            bg_vertexBuffer = Context.createVertexBuffer(4,4);
            (bg_vertexBuffer as VertexBuffer3D).uploadFromVector(_loc2_,0,4);
            projection = new Matrix3D();
            projection.identity();
            projection.appendTranslation(-410,-240,0);
            projection.appendScale(2 / 820,-2 / 480,0.01);
            Context.set2dBuffers();
            MSprite.setSpriteProgramm();
            setShadersConstants();
         }
      }
      
      internal static function setShadersConstants() : void
      {
      }
      
      internal static function createVertexBuffer(param1:int, param2:int) : *
      {
         return (context as Context3D).createVertexBuffer(param1,param2);
      }
      
      internal static function createIndexBuffer(param1:int) : *
      {
         return (context as Context3D).createIndexBuffer(param1);
      }
      
      public static function createProgramm(param1:String, param2:String) : *
      {
         var _loc3_:AGALMiniAssembler = new AGALMiniAssembler();
         _loc3_.assemble("vertex",param1);
         if(_loc3_.error)
         {
            throw new Error(_loc3_.error);
         }
         var _loc5_:AGALMiniAssembler = new AGALMiniAssembler();
         _loc5_.assemble("fragment",param2);
         if(_loc5_.error)
         {
            throw new Error(_loc5_.error);
         }
         var _loc4_:Program3D = (Context.context as Context3D).createProgram();
         _loc4_.upload(_loc3_.agalcode,_loc5_.agalcode);
         return _loc4_;
      }
      
      public static function set2dBuffers() : void
      {
         Context.currentVB = 13;
         var _loc1_:Context3D = context as Context3D;
         _loc1_.setProgramConstantsFromMatrix("vertex",8,projection,true);
         _loc1_.setBlendFactors("one","oneMinusSourceAlpha");
         _loc1_.setCulling("none");
         _loc1_.setVertexBufferAt(0,bg_vertexBuffer as VertexBuffer3D,0,"float2");
         _loc1_.setVertexBufferAt(1,bg_vertexBuffer as VertexBuffer3D,2,"float2");
      }
   }
}

