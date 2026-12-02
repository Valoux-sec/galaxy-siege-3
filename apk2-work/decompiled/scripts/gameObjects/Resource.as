package gameObjects
{
   import engine.MSprite;
   import gameObjects.scenes.GameplayScene;
   
   public class Resource extends MSprite
   {
      
      public var type:int;
      
      public var priority:int;
      
      public var underAttack:Boolean;
      
      public var spawnDist:Number;
      
      public function Resource()
      {
         super();
      }
      
      public function init(param1:Number, param2:Number) : void
      {
         underAttack = false;
         x = param1;
         y = param2;
         if(y >= 0)
         {
            spawnDist = -1;
         }
         else
         {
            spawnDist = GameplayScene.currentDistance;
         }
         x_Global = param1;
         y_Global = param2;
         xSpeed = 0;
         ySpeed = 0;
         rSpeed = Math.random() * 0.02 - 0.01;
      }
      
      override public function update() : void
      {
         xSpeed *= 0.99;
         ySpeed *= 0.99;
         y += GameplayScene.levelShift;
         if(!underAttack && y > 495)
         {
            if(spawnDist >= -0.4)
            {
               if(type == 0)
               {
                  GameplayScene.levelIronMinDist = Math.min(GameplayScene.levelIronMinDist,spawnDist);
               }
               else if(type == 1)
               {
                  GameplayScene.levelStarsMinDist = Math.min(GameplayScene.levelStarsMinDist,spawnDist);
               }
            }
            remove();
         }
      }
      
      public function onTake() : void
      {
      }
   }
}

