package gameObjects
{
   import engine.MSprite;
   import engine.sound.Sounder;
   import engine.system.stepTo;
   import gameObjects.scenes.GameplayScene;
   
   public class AlienBaseRay extends MSprite
   {
      
      private var delay:int;
      
      private var damage:int;
      
      private var CW:Number = 0;
      
      public var ender:MSprite;
      
      public function AlienBaseRay()
      {
         super();
      }
      
      override public function constructor() : void
      {
         damage = 1 + GameplayScene.getCurrentLevelNum() / 5;
         delay = 30;
         visible = false;
         CW = 0;
      }
      
      override public function update() : void
      {
         var _loc2_:Number = NaN;
         var _loc4_:Number = NaN;
         var _loc3_:Number = NaN;
         var _loc5_:Number = NaN;
         var _loc1_:Number = NaN;
         var _loc6_:int = 0;
         var _loc8_:GameplayScene;
         if(AlienHeart.started != 2 || ((_loc8_ = GameplayScene,Boolean(gameObjects.scenes.GameplayScene._gameIsEnded))) || delay > 0)
         {
            CW = stepTo(CW,0,0.05);
            if(CW == 0)
            {
               visible = false;
            }
            delay = delay - 1;
            if(delay == 0)
            {
               delay = -200;
               visible = true;
            }
         }
         if(delay < 0)
         {
            CW = stepTo(CW,Math.sqrt(damage) / 3,0.05);
            _loc2_ = parent.x_Global;
            _loc4_ = parent.y_Global;
            _loc3_ = Math.sin(parent.r_Global) * -10;
            _loc5_ = Math.cos(parent.r_Global) * 10;
            _loc1_ = 0;
            _loc6_ = 0;
            while(_loc6_ < 44)
            {
               _loc2_ += _loc3_;
               _loc4_ += _loc5_;
               _loc1_ += 5;
               for each(var _loc7_:Module in Unit.friends)
               {
                  if(Math.abs(_loc2_ - _loc7_.x_Global) <= 25)
                  {
                     if(Math.abs(_loc4_ - _loc7_.y_Global) <= 25)
                     {
                        if((delay & 0x0F) == 2)
                        {
                           _loc7_.damageIt(damage,_loc3_ * damage / 2,_loc5_ * damage / 2);
                        }
                        ender.r = Math.random() * 6.283185307179586;
                        if(Math.random() > 0.5)
                        {
                           ender.scaleX = 1;
                        }
                        else
                        {
                           ender.scaleX = -1;
                        }
                        _loc6_ = 10000000;
                        break;
                     }
                  }
               }
               _loc6_++;
            }
            if((delay & 0x0F) == 1)
            {
               Sounder.snd(28,CW);
            }
            ender.visible = CW > 0;
            ender.scale = CW;
            ender.x = _loc1_;
            y = _loc1_;
            scaleX = _loc1_ / 50;
            if(Math.random() > 0.5)
            {
               scaleX = -scaleX;
            }
            delay = delay + 1;
            if(delay == 0)
            {
               delay = Math.max(60,240 - GameplayScene.getCurrentLevelNum() * 5);
            }
         }
         if(Math.random() > 0.5)
         {
            scaleY = CW;
         }
         else
         {
            scaleY = -CW;
         }
      }
   }
}

