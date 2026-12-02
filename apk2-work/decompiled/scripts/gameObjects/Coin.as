package gameObjects
{
   import engine.Lib;
   import engine.MEngine;
   import engine.MSprite;
   import engine.MStage;
   import engine.sound.Sounder;
   
   public class Coin extends MSprite
   {
      
      public function Coin()
      {
         super();
      }
      
      public static function spawn() : void
      {
         var _loc2_:int = 0;
         var _loc1_:Coin = null;
         _loc2_ = 0;
         while(_loc2_ < 4)
         {
            _loc1_ = Lib.loadObject("coin");
            MStage.currentScene.addChild(_loc1_);
            _loc2_++;
         }
         Sounder.snd(23);
      }
      
      override public function constructor() : void
      {
         x = MEngine.mouseX;
         y = MEngine.mouseY;
         rSpeed = Math.random() * 0.4 - 0.2;
         ySpeed = Math.random() * -13;
         xSpeed = Math.random() * 8 - 4;
         animSpeed = Math.random() * 0.4;
         frame = Math.random() * 4;
      }
      
      override public function update() : void
      {
         ySpeed += 2;
         if(y > 480)
         {
            remove();
         }
      }
   }
}

