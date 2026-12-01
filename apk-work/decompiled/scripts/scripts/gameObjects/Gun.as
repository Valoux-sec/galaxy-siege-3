package gameObjects
{
   import engine.Lib;
   import engine.MEngine;
   import engine.MSprite;
   import engine.sound.Sounder;
   import engine.system.stepToR;
   import gameObjects.scenes.GameplayScene;
   
   public class Gun extends MSprite
   {
      
      public static var laserSeed:int = 7960;
      
      public static var alienGunSeed:int = 8099;
      
      public static var plasmaSeed:int = 92173;
      
      public static var rifleSeed2:int = 2221;
      
      public static var lockAll:Boolean;
      
      public static var all:Array = [];
      
      public var type:int;
      
      public var level:int;
      
      private var targrtR:Number = -1.570796;
      
      private var cR:Number = -1.570796;
      
      private var cRs:Number = 0;
      
      public var module:Module;
      
      public var shootPoint:Number;
      
      public var rocket:MSprite;
      
      public var rotationSpeed:Number = 0.05;
      
      private var midXspeed:Number = 0;
      
      private var midXt:Number = 0;
      
      private var fire:MSprite;
      
      private var backforce:Number;
      
      private var _baseImage:int;
      
      private var _seed:int;
      
      private var rTo:Number;
      
      public function Gun()
      {
         super();
      }
      
      public static function changeSeed() : void
      {
         rifleSeed2 = rifleSeed2 + 1;
         MEngine.debugOut(rifleSeed2);
         Module.repairContext();
      }
      
      override public function constructor() : void
      {
         rotationSpeed = 0.07;
         all.push(this);
         rocket = null;
         rTo = 3.141592653589793 / -2;
         fire = null;
      }
      
      public function updtaeView() : void
      {
         var _loc1_:int = 0;
         frame = -1;
         var _loc2_:int = 0;
         animation = 45;
         switch(type)
         {
            case 15:
               _loc2_ = 39;
               _loc1_ = laserSeed;
               break;
            case 30:
               if(!rocket)
               {
                  rocket = Lib.loadObject("rocketHolder");
                  addChild(rocket);
                  rocket.frame = (level - 1) * 2;
                  rocket.x = 0;
                  rocket.y = 0;
               }
               else
               {
                  rocket.retakeCurrentAnimAndPic();
               }
               _loc2_ = 34;
               break;
            case 10:
               if(level == 2)
               {
                  _loc1_ = rifleSeed2;
               }
               else
               {
                  _loc1_ = 53;
               }
               _loc2_ = 37;
               break;
            case 35:
               _loc1_ = alienGunSeed + level * 7;
               _loc2_ = 41;
               break;
            case 36:
               _loc1_ = plasmaSeed;
               _loc2_ = 163;
               break;
            case 50:
               _loc1_ = module.range + module.damage * 107 + module.bulletsCount * 10009;
               _loc2_ = 45;
               break;
            default:
               _loc2_ = 45;
         }
         _baseImage = _loc2_;
         _seed = _loc1_;
         updateFrameView();
         midX = Player.allMidPoints[frame];
         midXt = midX;
         midXspeed = 0;
         shootPoint = Player.allShootPoints[frame] + midX;
         if(type == 30)
         {
            shootPoint = 0;
            backforce = -1;
         }
         else
         {
            backforce = -Math.min(8,Math.sqrt(module.damage));
            if(!Module.dragTime)
            {
               if(!fire)
               {
                  fire = Lib.loadObject("engine.MSprite") as MSprite;
                  fire.x = shootPoint;
                  fire.y = 0;
                  fire.midX = 3;
                  fire.animation = 87;
                  fire.frame = module.bulletType;
                  fire.scale = (0.2 + Math.sqrt(module.damage) * 0.4) * 2;
                  fire.visible = false;
                  addChild(fire);
               }
            }
         }
      }
      
      public function updateFrameView() : void
      {
         if(rocket)
         {
            rocket.retakeCurrentAnimAndPic();
         }
         frame = -1;
         frame = Player.getGunTextureFrame(_baseImage,_seed,level);
         retakeCurrentAnimAndPic();
      }
      
      override public function destructor() : void
      {
         all.splice(all.indexOf(this),1);
      }
      
      override public function update() : void
      {
         tint = module.tint;
         if(!lockAll)
         {
            x = module.x;
            y = module.y;
            if(fire && fire.visible)
            {
               fire.alpha -= 0.1;
               if(fire.alpha <= 0)
               {
                  fire.visible = false;
               }
            }
            midX += midXspeed;
            midXspeed += (midX - midXt) / -20;
            midXspeed *= 0.8;
            if(module.target)
            {
               rTo = r + angleToTarget();
               r = stepToR(r,rTo,rotationSpeed);
            }
            else
            {
               if(Math.random() > 0.99)
               {
                  rTo = r + Math.random() * 0.8 - 0.4;
                  if(rTo < 0)
                  {
                     rTo += 6.283185307179586;
                  }
               }
               r = stepToR(r,rTo,rotationSpeed);
            }
         }
      }
      
      public function angleToTarget() : Number
      {
         var _loc1_:Number = Math.atan2(module.target.y_Global - y_Global,module.target.x_Global - x_Global);
         _loc1_ -= r_Global;
         if(_loc1_ > 3.141592653589793)
         {
            _loc1_ -= 6.283185307179586;
         }
         else if(_loc1_ < -3.141592653589793)
         {
            _loc1_ += 6.283185307179586;
         }
         return _loc1_;
      }
      
      public function shoot() : void
      {
         var _loc1_:GameplayScene = GameplayScene;
         if(!gameObjects.scenes.GameplayScene._gameIsEnded && Math.abs(angleToTarget()) <= rotationSpeed)
         {
            if(rocket)
            {
               rocket.visible = false;
            }
            if(fire)
            {
               fire.alpha = 1;
               fire.visible = true;
            }
            module.shoot(x_Global + Math.cos(r_Global) * shootPoint,y_Global + Math.sin(r_Global) * shootPoint,r_Global);
            midXspeed = backforce;
            switch(type)
            {
               case 15:
                  Sounder.snd(32,Math.min(1,0.5 + module.damage / 3));
                  break;
               case 35:
               case 36:
                  Sounder.snd(16,Math.min(1,0.5 + module.damage / 3));
                  break;
               case 30:
                  Sounder.snd(45 + Math.random() * 1.9999,Math.min(0.7,0.3 + module.damage / 10));
                  break;
               default:
                  Sounder.snd(22 + Math.random() * 2.9999,Math.min(0.7,0.3 + module.damage / 10));
            }
         }
      }
   }
}

