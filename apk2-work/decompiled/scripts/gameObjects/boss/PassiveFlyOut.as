package gameObjects.boss
{
   import gameObjects.scenes.GameplayScene;
   
   public class PassiveFlyOut extends BossDetail
   {
      
      public var flySpeed:Number;
      
      public function PassiveFlyOut()
      {
         super();
      }
      
      override public function update() : void
      {
         if(owner)
         {
            if(owner.currentHP <= 0)
            {
               if(owner.y >= 510 + owner.bounding)
               {
                  remove();
                  return;
               }
               tint = 0;
               x = x_Global;
               y = y_Global;
               r = r_Global;
               scale = scale_Global;
               rSpeed = (Math.random() - 0.5) * flySpeed;
               xSpeed = (x_Global - owner.x_Global) * flySpeed;
               ySpeed = (y_Global - owner.y_Global) * flySpeed;
               GameplayScene.sublayer.addChild(this);
               owner = null;
            }
            else
            {
               tint = owner.tint;
            }
         }
         else
         {
            y += GameplayScene.levelShift;
            xSpeed *= 0.96;
            ySpeed *= 0.96;
            rSpeed *= 0.99;
            if(outOfScreen())
            {
               remove();
            }
         }
      }
   }
}

