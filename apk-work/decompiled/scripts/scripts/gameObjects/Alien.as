package gameObjects
{
   import engine.Lib;
   import engine.MDisplayObject;
   import engine.MMovieClip;
   import engine.MSprite;
   import engine.sound.Sounder;
   import flash.geom.Point;
   import gameObjects.scenes.GameplayScene;
   
   public class Alien extends Unit
   {
      
      public static var loseControll:Boolean;
      
      public static var resSapwnQuantity:int;
      
      public static var globalTargetX:Number;
      
      public static var globalTargetY:Number;
      
      public static var globalTargetPhase:Number = 0;
      
      public static var globalTargetPhase2:Number = 0;
      
      public static var globalTargetSpeed1:Number = 0.01;
      
      public static var globalTargetSpeed2:Number = 0.00273;
      
      public static var settingsSmall:AlienSettings = new AlienSettings();
      
      public static var settingsMiddle:AlienSettings = new AlienSettings();
      
      public static var settingsBig:AlienSettings = new AlienSettings();
      
      private static var p:Point = new Point();
      
      public var wawePower:Number;
      
      public var waweFrequence:Number;
      
      public var speed:Number;
      
      public var attackSpeed:Number;
      
      private var phase:Number = 0;
      
      private var attackState:Boolean;
      
      public var isCamicadze:Boolean;
      
      public var attackPoint:Number;
      
      public var orderY:int;
      
      public var orderX:int;
      
      private var distance:Number;
      
      public function Alien()
      {
         super();
      }
      
      public static function processGobalTarget() : void
      {
         globalTargetPhase += globalTargetSpeed1;
         globalTargetPhase2 += globalTargetSpeed2;
         if(globalTargetPhase > 6.283185307179586)
         {
            globalTargetPhase -= 6.283185307179586;
         }
         if(globalTargetPhase2 > 6.283185307179586)
         {
            globalTargetPhase2 -= 6.283185307179586;
         }
         var _loc1_:Number = Math.sin(globalTargetPhase2) * 60 + 80;
         globalTargetX = GameplayScene.ship.x_Global + Math.sin(globalTargetPhase) * _loc1_;
         globalTargetY = GameplayScene.ship.y_Global + Math.cos(globalTargetPhase) * _loc1_ / 2 + 50;
      }
      
      public static function killAll() : void
      {
         var _loc1_:Bullet = null;
         loseControll = true;
         for each(var _loc2_:MDisplayObject in GameplayScene.mainLayer)
         {
            if(_loc2_ is Bullet)
            {
               _loc1_ = _loc2_ as Bullet;
               if(_loc1_.target && !_loc1_.target.isEnemy)
               {
                  _loc1_.target = null;
               }
            }
         }
      }
      
      override public function constructor() : void
      {
         super.constructor();
         recalcGlobals();
         attackState = false;
         phase = Math.random() * 6.283185307179586;
         orderX = (Random.g() & 0x7F) - 64;
         orderY = (Random.g() & 0x7F) - 64;
      }
      
      override public function init(param1:Boolean) : void
      {
         super.init(param1);
         bulletType = Galaxy.bulletType;
      }
      
      override public function updateLogic() : void
      {
         var _loc3_:Number = NaN;
         var _loc1_:MMovieClip = null;
         if(currentHP < -99)
         {
            currentHP = currentHP - 1;
            if(currentHP < -105)
            {
               remove();
            }
            return;
         }
         if(size > 50)
         {
            for each(var _loc2_:MSprite in childrens)
            {
               _loc2_.tint = tint;
            }
         }
         if(loseControll)
         {
            xSpeed *= 0.96;
            ySpeed *= 0.96;
            animSpeed = 0.06;
            if((GameplayScene.time & 2) == 0)
            {
               x += 2;
            }
            else
            {
               x -= 2;
            }
            scale += 0.003 + Math.random() * -0.0028;
            if(scale > 1.15)
            {
               damageIt(currentHP,0,0);
            }
         }
         if(y_Global > 520)
         {
            y -= y_Global - 520;
         }
         if(target)
         {
            _loc3_ = angleTo(target.x_Global,target.y_Global);
         }
         else
         {
            attackState = false;
            _loc3_ = angleTo(globalTargetX + orderX,globalTargetY + orderY);
         }
         if(!attackState)
         {
            _loc3_ += Math.sin(phase) * wawePower;
            if(Math.random() > 0.99)
            {
               frame = 1;
               animSpeed = 0.05;
               if(size >= 64)
               {
                  if(Math.random() > 0.9)
                  {
                     scream();
                  }
               }
            }
         }
         phase += waweFrequence;
         if(phase > 6.283185307179586)
         {
            findClosestTarget();
            if(target)
            {
               if(isShooter)
               {
                  distance = Math.max(range,target.bounds) + 24;
               }
               else
               {
                  distance = Math.max(attackPoint,target.bounds) + 24;
               }
            }
            phase -= 6.283185307179586;
         }
         rSpeed += _loc3_ / 80;
         rSpeed *= 0.9;
         if(attackState)
         {
            xSpeed += Math.cos(r) * attackSpeed;
            ySpeed += Math.sin(r) * attackSpeed;
            if(targetIsClosestThat(attackPoint + target.bounds))
            {
               Module.attacker = this;
               target.damageIt(damage,xSpeed,ySpeed);
               xSpeed = -xSpeed;
               ySpeed = -ySpeed;
               _loc1_ = Lib.loadObject("beamM") as MMovieClip;
               _loc1_.x = x_Global + Math.cos(r_Global) * attackPoint;
               _loc1_.y = y_Global + Math.sin(r_Global) * attackPoint;
               _loc1_.r = r_Global;
               _loc1_.scale = Math.min(2,0.3 + damage / 10);
               GameplayScene.addToBulletsLayer(_loc1_);
               if(isCamicadze)
               {
                  this.damageIt(currentHP,xSpeed,ySpeed);
               }
               else
               {
                  rSpeed = Math.random() * 0.2 - 0.1;
                  attackState = false;
                  frame = 2;
                  animSpeed = 0.03 + Math.random() * 0.05;
               }
            }
         }
         else
         {
            if(frame == 0)
            {
               animSpeed = 0;
            }
            if(targetIsClosestThat(distance))
            {
               if(currentDelay <= 0)
               {
                  if(isShooter)
                  {
                     shoot(x_Global + Math.cos(r) * attackPoint,y_Global + Math.sin(r) * attackPoint,r_Global);
                  }
                  else
                  {
                     attackState = true;
                     animSpeed = 0.2;
                     xSpeed = Math.cos(r) * speed * 30;
                     ySpeed = Math.sin(r) * speed * 30;
                  }
                  currentDelay = delay;
               }
               xSpeed -= Math.cos(r) * speed;
               ySpeed -= Math.sin(r) * speed;
            }
            else
            {
               xSpeed += Math.cos(r) * speed;
               ySpeed += Math.sin(r) * speed;
            }
         }
         xSpeed *= 0.95;
         ySpeed *= 0.95;
      }
      
      private function scream() : void
      {
         var _loc2_:Number = NaN;
         GameplayScene.spawnExplode("scream",x_Global,y_Global);
         for each(var _loc1_:Unit in Unit.enemies)
         {
            if(_loc1_.size < 2)
            {
               p.x = _loc1_.x_Global - x_Global;
               p.y = _loc1_.y_Global - y_Global;
               _loc2_ = p.length;
               p.normalize(4);
               _loc1_.xSpeed += p.x / _loc2_;
               _loc1_.ySpeed += p.y / _loc2_;
            }
         }
      }
      
      override public function damageIt(param1:int, param2:Number, param3:Number) : void
      {
         super.damageIt(param1,param2,param3);
         frame = 1;
         animSpeed = 0.07;
      }
      
      override public function onDie() : void
      {
         var _loc4_:MSprite = null;
         var _loc1_:MDisplayObject = null;
         var _loc2_:Resource = null;
         GameplayScene.score++;
         currentHP = -100;
         if(bounds < 20)
         {
            Sounder.snd(47,0.5 + Math.random() * 0.5);
            _loc4_ = GameplayScene.spawnExplode("exp_a_s",x_Global,y_Global) as MSprite;
            _loc4_.xSpeed = xSpeed / 2;
            _loc4_.ySpeed = ySpeed / 2;
         }
         else
         {
            _loc4_ = GameplayScene.spawnExplode("exp_a_b",x_Global,y_Global) as MSprite;
            _loc4_.xSpeed = xSpeed / 2;
            _loc4_.ySpeed = ySpeed / 2;
            _loc1_ = getChildrenByName("b");
            if(_loc1_)
            {
               Sounder.snd(49,0.5 + Math.random() * 0.5);
               _loc1_.remove();
            }
            else
            {
               Sounder.snd(48,0.5 + Math.random() * 0.5);
            }
            LosedDetail.makeLosedAllChildrens(this);
         }
         var _loc3_:int = size + Math.random() * resSapwnQuantity;
         while(_loc3_ >= resSapwnQuantity)
         {
            _loc2_ = GameplayScene.spawnResource(x_Global,y_Global);
            _loc2_.xSpeed = Math.random() * 6 - 3;
            _loc2_.ySpeed = Math.random() * 6 - 3;
            _loc2_.moving = true;
            _loc3_ -= 90;
         }
      }
   }
}

