package gameObjects
{
   import engine.MSprite;
   import engine.system.call;
   import gameObjects.scenes.GameplayScene;
   
   public class StaticUnit extends Unit
   {
      
      protected var px:Number;
      
      protected var py:Number;
      
      public var onDieCall:String;
      
      public function StaticUnit()
      {
         super();
      }
      
      override public function init(param1:Boolean) : void
      {
         super.init(param1);
         px = x;
         py = y;
         currentDelay = Math.random() * delay;
      }
      
      override public function updateLogic() : void
      {
         if(currentHP <= 0)
         {
            delay = delay - 1;
            if(delay <= -1)
            {
               remove();
            }
         }
         for each(var _loc1_:MSprite in childrens)
         {
            _loc1_.tint = tint;
         }
         xSpeed += (px - x) / 40;
         ySpeed += (py - y) / 40;
         xSpeed *= 0.9;
         ySpeed *= 0.9;
      }
      
      override public function onDie() : void
      {
         if(onDieCall)
         {
            call(onDieCall,this);
         }
         GameplayScene.spawnExplode("exp_a_b",x_Global,y_Global);
         delay = 2;
      }
   }
}

