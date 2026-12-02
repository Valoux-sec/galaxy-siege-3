package gameObjects
{
   import engine.achievements.AchievementButton;
   import engine.sound.Sounder;
   import engine.system.stepTo;
   import gameObjects.boss.Boss;
   import gameObjects.scenes.GameplayScene;
   
   public class Enemy extends Unit
   {
      
      public var danger:int = 1;
      
      public var dieSnd:int = 51;
      
      public var delay:int = 0;
      
      protected var dieAnimShowed:Boolean;
      
      public var courseX:Number;
      
      public var courseY:Number;
      
      public function Enemy()
      {
         super();
      }
      
      override public function constructor() : void
      {
         GameplayScene.allEnemies.push(this);
         super.constructor();
         dieAnimShowed = false;
         delay = 0;
      }
      
      override public function onDie() : void
      {
         var _loc2_:int = 0;
         var _loc1_:Resource = null;
         super.onDie();
         GameplayScene.allEnemies.splice(GameplayScene.allEnemies.indexOf(this),1);
         if(Math.random() > Ship.chanceToRes)
         {
            if(!(this is Boss))
            {
               _loc2_ = 0;
               while(_loc2_ < HP)
               {
                  if(Math.random() > 0.9)
                  {
                     _loc1_ = GameplayScene.spawnResource("res_star",x_Global,y_Global);
                  }
                  else
                  {
                     _loc1_ = GameplayScene.spawnResource("res_iron",x_Global,y_Global);
                  }
                  _loc1_.xSpeed = -1 + Math.random() * 2;
                  _loc1_.ySpeed = -1 + Math.random() * 2;
                  _loc2_ += 6;
               }
            }
         }
         Sounder.snd(dieSnd);
         AchievementButton.giveIt("KILL200");
      }
      
      public function init(param1:int) : void
      {
         x = param1;
         y = -bounding - 15;
         courseX = Random.g() % 20 / 50 - 0.2;
         courseY = 0.1 + Random.g() % 20 / 20;
         r = Math.atan2(courseY,courseX);
         recalcGlobals();
      }
      
      override public function update() : void
      {
         var _loc1_:int = 0;
         y += GameplayScene.levelShift;
         super.update();
         delay = delay - 1;
         if(delay == firerate - 8)
         {
            frame = 0;
         }
         if(y >= 510 + bounding)
         {
            currentHP -= 200;
            if(currentHP < -500)
            {
               _loc1_ = GameplayScene.allEnemies.indexOf(this);
               if(_loc1_ >= 0)
               {
                  GameplayScene.allEnemies.splice(_loc1_,1);
               }
               remove();
            }
            return;
         }
         if(currentHP <= 0)
         {
            if(frame == 0 && dieAnimShowed)
            {
               remove();
            }
            else if(frame == 1)
            {
               dieAnimShowed = true;
            }
            return;
         }
         if(target)
         {
            if(target.currentHP > 0)
            {
               attackProcess();
            }
            else
            {
               target = null;
               courseX = Math.random() - 0.5;
               courseY = 1;
            }
         }
         else if((phase & 0x1F) == 0)
         {
            target = getClosestAlive(GameplayScene.allFriends,quadRange);
         }
         rSpeed *= 0.99;
         ySpeed = stepTo(ySpeed,courseY,0.1);
         xSpeed = stepTo(xSpeed,courseX,0.1);
      }
      
      override public function onDamage(param1:int) : void
      {
         super.onDamage(param1);
         if(param1 > 0)
         {
            if(Math.random() > 0.5)
            {
               Sounder.snd(47);
            }
            else
            {
               Sounder.snd(48);
            }
         }
      }
      
      public function attackProcess() : void
      {
         courseX += (target.x_Global - x) / 100;
         courseY += (target.y_Global - y) / 100;
         courseX *= 0.9;
         courseY *= 0.9;
         r = Math.atan2(ySpeed,xSpeed);
         if(dist(target) < boundingR + target.boundingR)
         {
            Shield.damageX = x_Global;
            Shield.damageY = y_Global;
            target.onDamage(damage);
            onDamage(currentHP);
         }
      }
   }
}

