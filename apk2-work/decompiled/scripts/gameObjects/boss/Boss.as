package gameObjects.boss
{
   import engine.Lib;
   import engine.achievements.AchievementButton;
   import engine.sound.Music;
   import engine.sound.Sounder;
   import gameObjects.Enemy;
   import gameObjects.Resource;
   import gameObjects.Unit;
   import gameObjects.scenes.GameplayScene;
   
   public class Boss extends Enemy
   {
      
      public var dieDelay:int;
      
      public var widthQ:Number = 200;
      
      public var y_shift:Number = 0;
      
      private var screamed:Boolean;
      
      private var phasex:Number = 0;
      
      private var phasey:Number = 0;
      
      public function Boss()
      {
         super();
      }
      
      override public function constructor() : void
      {
         super.constructor();
         screamed = false;
      }
      
      override public function onDie() : void
      {
      }
      
      override public function update() : void
      {
         var _loc4_:int = 0;
         var _loc2_:Resource = null;
         var _loc5_:PassiveFlyOut = null;
         phasex += 0.003;
         if(phasex > 6.283185307179586)
         {
            phasex -= 6.283185307179586;
         }
         xSpeed += (Math.sin(phasex) * widthQ + 375 - x) / 160;
         xSpeed *= 0.8;
         phasey += 0.05;
         if(phasey > 6.283185307179586)
         {
            phasey -= 6.283185307179586;
            if(Math.random() > 0.9)
            {
               if(Math.random() > 0.33)
               {
                  if(Math.random() > 0.5)
                  {
                     Sounder.snd(17);
                  }
                  else
                  {
                     Sounder.snd(18);
                  }
               }
               else
               {
                  Sounder.snd(21);
               }
            }
         }
         var _loc1_:Number = Math.min(GameplayScene.ship.upB * GameplayScene.ship.cos_Global,GameplayScene.ship.leftB * GameplayScene.ship.sin_Global);
         ySpeed += (Math.sin(phasey) * 30 + 260 + y_shift + _loc1_ - y) / 120;
         ySpeed *= 0.8;
         rSpeed += (3.141592653589793 / 2 - r) / 80;
         rSpeed *= 0.9;
         if(tint > 0)
         {
            tint -= 0.15;
         }
         else
         {
            tint = 0;
         }
         if(currentHP <= 1)
         {
            if(!screamed)
            {
               Music.stop();
               Sounder.snd(19);
               screamed = true;
            }
            for each(var _loc3_:Unit in GameplayScene.allEnemies)
            {
               if(_loc3_ != this)
               {
                  _loc3_.onDamage(_loc3_.currentHP);
               }
            }
            dieDelay = dieDelay - 1;
            if(dieDelay > 0)
            {
               currentHP = 1;
               if((dieDelay & 0x0F) == 9)
               {
                  GameplayScene.spawnExlpodeBigGreen(x - Math.random() * 180 + 90,y - Math.random() * 180 + 90);
               }
            }
            else if(dieDelay == 0)
            {
               currentHP = 0;
               animation = 0;
               GameplayScene.spawnExlpodeVeryBig(x,y);
               _loc4_ = 0;
               while(_loc4_ < 7)
               {
                  _loc2_ = GameplayScene.spawnResource("res_iron",x_Global,y_Global);
                  _loc2_.xSpeed = -3 + Math.random() * 6;
                  _loc2_.ySpeed = -3 + Math.random() * 6;
                  _loc2_ = GameplayScene.spawnResource("res_star",x_Global,y_Global);
                  _loc2_.xSpeed = -3 + Math.random() * 6;
                  _loc2_.ySpeed = -3 + Math.random() * 6;
                  _loc4_++;
               }
               if(name == "boss_1")
               {
                  AchievementButton.giveIt("KILLBOSS1");
               }
               else if(name == "boss_3")
               {
                  AchievementButton.giveIt("KILLBOSS3");
               }
               else if(name == "boss_5")
               {
                  AchievementButton.giveIt("KILLBOSS5");
               }
               else if(name == "boss_9")
               {
                  AchievementButton.giveIt("WINNER");
               }
               else if(name == "boss_8")
               {
                  _loc4_ = 0;
                  while(_loc4_ < 3)
                  {
                     _loc5_ = Lib.loadObject("boss_spore") as PassiveFlyOut;
                     _loc5_.xSpeed = Math.random() * 10 - 5;
                     _loc5_.ySpeed = Math.random() * 10 - 5;
                     _loc5_.r = Math.random() * 6.283185307179586;
                     _loc5_.rSpeed = Math.random() * 0.2 - 0.1;
                     _loc5_.x = x_Global + _loc5_.xSpeed * 5;
                     _loc5_.y = y_Global + _loc5_.ySpeed * 5;
                     GameplayScene.sublayer.addChild(_loc5_);
                     _loc4_++;
                  }
               }
            }
            else if(dieDelay == -10)
            {
               remove();
            }
         }
      }
   }
}

