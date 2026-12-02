package gameObjects
{
   import engine.MSprite;
   import gameObjects.scenes.GameplayScene;
   
   public class DronTaker extends MSprite
   {
      
      protected var resTarget:Resource;
      
      private var taked:Boolean;
      
      public var parentModule:Taker;
      
      public var xShift:Number;
      
      private var delay:int;
      
      protected var xd:Number;
      
      protected var yd:Number;
      
      public function DronTaker()
      {
         super();
      }
      
      override public function destructor() : void
      {
         if(resTarget)
         {
            resTarget.underAttack = false;
         }
      }
      
      override public function constructor() : void
      {
         resTarget = null;
         taked = false;
         delay = 0;
         xShift = 0;
      }
      
      public function updateTaker() : void
      {
         if(resTarget)
         {
            if(taked)
            {
               xd = parentModule.x_Global - x;
               yd = parentModule.y_Global - y;
               retireProcess();
               resTarget.x = x + cos_Global * 12;
               resTarget.y = y + sin_Global * 12;
               if(Math.abs(yd) < 9)
               {
                  if(Math.abs(xd) < 9)
                  {
                     taked = false;
                     parentModule.resTake(resTarget);
                     frame = 2;
                     resTarget = null;
                     delay = 60;
                  }
               }
            }
            else
            {
               xd = resTarget.x - x;
               yd = resTarget.y - y;
               goOnProcess();
               if(Math.abs(xd) < 9)
               {
                  if(Math.abs(yd) < 9)
                  {
                     taked = true;
                     frame = 1;
                     xSpeed *= 0.5;
                     ySpeed *= 0.5;
                     resTarget.r += 0.1;
                     resTarget.rSpeed = 0;
                     resTarget.xSpeed = 0;
                     resTarget.ySpeed = 0;
                  }
               }
            }
         }
         else
         {
            delay = delay - 1;
            if(delay < 0)
            {
               if((Unit.phase & 0x0F) == 0)
               {
                  resTarget = parentModule.getClosestRes();
                  if(resTarget)
                  {
                     onFlyOut();
                     frame = 0;
                     resTarget.underAttack = true;
                  }
               }
            }
            if(!isNaN(parentModule.cos_Global))
            {
               x = parentModule.x_Global + xShift * parentModule.cos_Global;
               y = parentModule.y_Global + xShift * parentModule.sin_Global;
            }
         }
         y += GameplayScene.levelShift;
      }
      
      protected function retireProcess() : void
      {
         r = Math.atan2(-yd,-xd);
         x -= cos_Global * 2;
         y -= sin_Global * 2;
      }
      
      protected function goOnProcess() : void
      {
         r = Math.atan2(yd,xd);
         x += cos_Global * 2;
         y += sin_Global * 2;
      }
      
      protected function onFlyOut() : void
      {
      }
   }
}

