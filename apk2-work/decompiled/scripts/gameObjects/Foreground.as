package gameObjects
{
   import engine.MSprite;
   import gameObjects.scenes.GameplayScene;
   
   public class Foreground extends MSprite
   {
      
      public function Foreground()
      {
         super();
      }
      
      override public function constructor() : void
      {
         newPos();
      }
      
      private function newPos() : void
      {
         var _loc1_:Number = 0.5 + Math.random() * 0.5;
         _loc1_ -= GameplayScene.time / 1050;
         if(_loc1_ <= 0)
         {
            remove();
            return;
         }
         y = -10;
         x = 15 + Math.random() * 720;
         alpha = _loc1_;
         scale = _loc1_;
         ySpeed = 25 * _loc1_;
      }
      
      override public function update() : void
      {
         if(y > 480)
         {
            newPos();
         }
      }
   }
}

