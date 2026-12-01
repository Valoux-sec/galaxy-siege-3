package gameObjects
{
   import engine.MSprite;
   import engine.achievements.AchievementButton;
   import engine.sound.Music;
   import engine.sound.Sounder;
   import gameObjects.scenes.GameplayScene;
   
   public class AlienHeart extends StaticUnit
   {
      
      public static var started:int;
      
      public static var isDie:Boolean;
      
      private var beamFrequ:int;
      
      private var beamPhase:int;
      
      private var scaleSpeed:Number = 0;
      
      public var posX:Number = 0;
      
      public var posY:Number = 0;
      
      public var baseUnits:Array = [];
      
      public function AlienHeart()
      {
         super();
      }
      
      private static function bossSound() : void
      {
         Sounder.snd(52 + Math.random() * 2.9999);
      }
      
      override public function constructor() : void
      {
         isDie = false;
         super.constructor();
         started = 0;
         px = NaN;
         baseUnits.length = 0;
      }
      
      override public function damageIt(param1:int, param2:Number, param3:Number) : void
      {
         if(started != 2)
         {
            return;
         }
         super.damageIt(param1,param2,param3);
         var _loc4_:Number = currentHP / HP;
         beamFrequ = _loc4_ * _loc4_ * 200 + 10;
         AlienBaseItem.frame2forAll();
      }
      
      override public function init(param1:Boolean) : void
      {
         super.init(param1);
         beamFrequ = 1000000000;
         beamPhase = 0;
         for each(var _loc2_:StaticUnit in baseUnits)
         {
            _loc2_.init(param1);
         }
      }
      
      override public function updateLogic() : void
      {
         var _loc9_:int = 0;
         var _loc2_:Number = NaN;
         var _loc3_:Number = NaN;
         var _loc4_:Number = NaN;
         var _loc6_:Number = NaN;
         var _loc1_:Number = NaN;
         var _loc8_:Number = NaN;
         var _loc7_:Number = NaN;
         var _loc5_:MSprite = null;
         AlienBaseItem.globalUpdate();
         if(started == 0)
         {
            GameplayScene.pointToThisTarget(this);
            started = 1;
         }
         else if(started == 1)
         {
            if(GameplayScene.lockScreenCounter <= 0)
            {
               if(Math.abs(x_Global - GameplayScene.ship.x_Global) < 500)
               {
                  if(Math.abs(y_Global - GameplayScene.ship.y_Global) < 300)
                  {
                     init(true);
                     started = 2;
                     AlienBaseItem.playAll();
                     switch(GameplayScene.getCurrentLevelNum() % 3)
                     {
                        case 0:
                           _loc9_ = 7;
                           break;
                        case 1:
                           _loc9_ = 55;
                           break;
                        case 2:
                           _loc9_ = 57;
                     }
                     Music.resetPosition(_loc9_,6);
                     Music.playMusic(_loc9_,6);
                     bossSound();
                  }
               }
            }
         }
         else
         {
            super.updateLogic();
            if(started == 2)
            {
               GameplayScene.lockScreenCounter = 56120;
               _loc2_ = 375 - x_Global + posX;
               _loc3_ = 240 - y_Global + posY;
               _loc4_ = 0;
               _loc6_ = 0;
               if(_loc2_ < -5)
               {
                  _loc4_ = -1;
               }
               else if(_loc2_ > 5)
               {
                  _loc4_ = 1;
               }
               if(_loc3_ < -5)
               {
                  _loc6_ = -1;
               }
               else if(_loc3_ > 5)
               {
                  _loc6_ = 1;
               }
               GameplayScene.mainLayer.x += _loc4_;
               GameplayScene.layerY += _loc6_;
               if(currentHP <= 0)
               {
                  if(delay <= 0)
                  {
                     Sounder.snd(50);
                     _loc1_ = 6.283185307179586;
                     while(_loc1_ >= 0)
                     {
                        _loc8_ = Math.cos(_loc1_) * 8;
                        _loc7_ = Math.sin(_loc1_) * 8;
                        _loc5_ = GameplayScene.spawnExplode("exp_a_b",x_Global + _loc8_,y_Global + _loc7_) as MSprite;
                        _loc5_.xSpeed = _loc8_;
                        _loc5_.ySpeed = _loc7_;
                        _loc1_ -= 0.6;
                     }
                     AlienBaseItem.destroyAll();
                     remove();
                     GameplayScene.showWinPanel();
                  }
                  else if((delay & 0x0F) == 4)
                  {
                     Sounder.snd(48);
                     AlienBaseItem.frame2forAll();
                     GameplayScene.tryas(Math.random() * 40 + 20);
                     GameplayScene.spawnExplode("exp_a_b",x_Global + Math.random() * 80 - 40,y_Global + Math.random() * 80 - 40);
                  }
                  beamPhase = beamPhase - 1;
                  scaleSpeed = (0.86 - scale) / 5;
                  if((beamPhase & 2) != 0)
                  {
                     scale += 0.03;
                  }
               }
               else
               {
                  delay = delay + 1;
                  if(delay >= beamFrequ)
                  {
                     delay = 0;
                     beamPhase = 8;
                  }
                  if(beamPhase > 0)
                  {
                     beamPhase = beamPhase - 1;
                     scaleSpeed = (0.76 - scale) / 5;
                     if((beamPhase & 2) != 0)
                     {
                        scale += 0.03;
                     }
                  }
                  else
                  {
                     scaleSpeed = (1 - scale) / 10;
                  }
               }
               scaleSpeed *= 0.9;
               scale += scaleSpeed;
            }
         }
      }
      
      override public function onDie() : void
      {
         AchievementButton.giveIt("KILL3BOSS");
         Sounder.snd(51);
         isDie = true;
         Music.stop();
         AlienBaseItem.stopAll();
         GameplayScene.win();
         for each(var _loc1_:Unit in baseUnits)
         {
            _loc1_.damageIt(_loc1_.currentHP,0,0);
         }
         super.onDie();
         delay = HP / 2 + 100;
      }
   }
}

