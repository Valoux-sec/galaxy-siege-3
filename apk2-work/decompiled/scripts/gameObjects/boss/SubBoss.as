package gameObjects.boss
{
   import engine.system.stepToR;
   import gameObjects.Unit;
   import gameObjects.scenes.GameplayScene;
   
   public class SubBoss extends Unit
   {
      
      public function SubBoss()
      {
         super();
      }
      
      override public function constructor() : void
      {
         GameplayScene.allEnemies.push(this);
         super.constructor();
         frame = 0;
      }
      
      override public function onDie() : void
      {
         GameplayScene.allEnemies.splice(GameplayScene.allEnemies.indexOf(this),1);
         frame = 1;
         GameplayScene.spawnExlpodeBig(x_Global,y_Global);
      }
      
      override public function update() : void
      {
         if(frame == 0)
         {
            if(currentHP <= 0)
            {
               onDie();
            }
         }
         xSpeed += x / -130;
         ySpeed += y / -130;
         xSpeed *= 0.98;
         ySpeed *= 0.98;
         rSpeed *= 0.98;
         r = stepToR(r,0,0.01);
         super.update();
      }
   }
}

