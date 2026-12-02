package gameObjects
{
   import engine.Lib;
   import engine.MMovieClip;
   import engine.MSprite;
   import engine.sound.Sounder;
   import engine.system.stepToR;
   import gameObjects.scenes.GameplayScene;
   
   public class Gun extends Module
   {
      
      protected static var sndNum:int = 26;
      
      protected static var sx:Number;
      
      protected static var sy:Number;
      
      public var g:MSprite;
      
      private var shootDelay:int;
      
      private var currentShoot:int;
      
      public var gunLen:Number;
      
      public var gunW:Number;
      
      public var fireDelay:int = 115;
      
      protected var gSpeed:Number;
      
      private var rto:Number;
      
      protected var gunPhase:Number;
      
      public function Gun()
      {
         super();
      }
      
      override public function constructor() : void
      {
         fireDelay = 60;
         super.constructor();
         gSpeed = 0;
      }
      
      override public function landing() : void
      {
         super.landing();
         rto = g.r;
         g.frame = 0;
         currentShoot = firerate;
         gunPhase = gunW;
      }
      
      override public function updateLogic() : void
      {
         gSpeed += g.midX / -10;
         gSpeed *= 0.7;
         g.midX += gSpeed;
         shootDelay = shootDelay - 1;
         if(shootDelay < 55)
         {
            g.frame = 0;
            if(shootDelay < -115)
            {
               currentShoot = firerate;
            }
         }
         if(target)
         {
            if(target.currentHP > 0)
            {
               rto = Math.atan2(target.y_Global - y_Global,target.x_Global - x_Global) - r_Global;
               if(shootDelay <= 0)
               {
                  if(Math.abs(rto - g.r) < 0.1 || Math.abs(Math.abs(rto - g.r) - 6.283185307179586) < 0.1)
                  {
                     if(!GameplayScene.winned)
                     {
                        gSpeed = Math.min(4,damage) * -3;
                        shot();
                     }
                     currentShoot = currentShoot - 1;
                     if(currentShoot <= 0)
                     {
                        findTarget();
                        currentShoot = firerate;
                        shootDelay = fireDelay + Math.random() * 10;
                     }
                     else
                     {
                        shootDelay = 10;
                     }
                  }
               }
            }
            else
            {
               target = null;
            }
         }
         else if(shootDelay < 10 && (phase & 0x1F) == 0)
         {
            if(Math.random() > 0.6)
            {
               rto = -2.07 + Math.random();
            }
            findTarget();
         }
         g.r = stepToR(g.r,rto,0.1);
      }
      
      public function findTarget() : void
      {
         target = getClosestAlive(GameplayScene.allEnemies,quadRange);
      }
      
      public function shot() : void
      {
         var _loc1_:MMovieClip = null;
         Sounder.snd(sndNum);
         sndNum = sndNum + 1;
         if(sndNum > 28)
         {
            sndNum = 26;
         }
         sx = x_Global + g.cos_Global * gunLen;
         sy = y_Global + g.sin_Global * gunLen;
         if(canBeUpgraded && Module.upgradedByVide)
         {
            GameplayScene.shootPlasma(sx,sy,target,damage);
            _loc1_ = Lib.loadObject("plasmaFire");
            _loc1_.r = Math.random() * 6.283185307179586;
            _loc1_.x = sx;
            _loc1_.y = sy;
            _loc1_.r = g.r_Global;
            GameplayScene.bullets.addChild(_loc1_);
         }
         else
         {
            GameplayScene.shootBullet(sx,sy,target,damage);
            _loc1_ = Lib.loadObject("gunFire");
            _loc1_.x = sx;
            _loc1_.y = sy;
            _loc1_.r = g.r_Global;
            GameplayScene.bullets.addChild(_loc1_);
         }
      }
   }
}

