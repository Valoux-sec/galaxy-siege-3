package gameObjects
{
   import engine.Lib;
   import engine.MSprite;
   import engine.sound.Sounder;
   import flash.geom.Point;
   import gameObjects.scenes.GameplayScene;
   
   public class AlieBaseTaker extends MSprite
   {
      
      private static var p:Point = new Point();
      
      private var delay:int;
      
      private var phase:int;
      
      private var phaseX:Number = Math.random() * 6.283185307179586;
      
      private var phaseY:Number = Math.random() * 6.283185307179586;
      
      private var target:Unit;
      
      private var link:MSprite;
      
      private var addedLink:MSprite;
      
      public function AlieBaseTaker()
      {
         super();
      }
      
      public static function linkPonts(param1:MSprite, param2:Number, param3:Number, param4:Number, param5:Number) : void
      {
         param1.x = (param2 + param4) / 2;
         param1.y = (param3 + param5) / 2;
         param1.r = Math.atan2(param3 - param5,param2 - param4);
         p.x = param2 - param4;
         p.y = param3 - param5;
         param1.scaleX = p.length / 118;
         param1.scaleY = 1 / (0.1 + param1.scaleX);
      }
      
      override public function constructor() : void
      {
         link = null;
         target = null;
         phase = 0;
         delay = 70 + Math.random() * 80;
      }
      
      override public function update() : void
      {
         var _loc1_:Number = NaN;
         var _loc2_:Number = NaN;
         var _loc3_:MSprite = null;
         if(AlienHeart.started == 2 && !AlienHeart.isDie)
         {
            var _loc4_:GameplayScene = GameplayScene;
            if(gameObjects.scenes.GameplayScene._gameIsEnded)
            {
               phase = 0;
               delay = 100000;
               frame = 0;
            }
            if(!link)
            {
               link = parent.getChildrenByName("lair_link") as MSprite;
            }
            switch(phase)
            {
               case 0:
                  delay = delay - 1;
                  if(delay == 0)
                  {
                     target = Unit.findClosestModule(x_Global,y_Global);
                     phase = 1;
                  }
                  phaseX += 0.04;
                  phaseY += 0.026;
                  if(phaseX > 6.283185307179586)
                  {
                     phaseX -= 6.283185307179586;
                  }
                  if(phaseY > 6.283185307179586)
                  {
                     phaseY -= 6.283185307179586;
                  }
                  r = Math.sin(phaseX) / 4;
                  _loc1_ = r * 200;
                  _loc2_ = 40 + Math.sin(phaseY) * 20;
                  break;
               case 1:
                  _loc1_ = target.x_Global - parent.x_Global;
                  _loc2_ = target.y_Global - parent.y_Global;
                  if(Math.abs(x_Global - target.x_Global) < 14)
                  {
                     if(Math.abs(y_Global - target.y_Global) < 14)
                     {
                        Sounder.snd(35);
                        midY = -22;
                        frame = 1;
                        delay = 130;
                        phase = 2;
                        target.xSpeed = xSpeed;
                        target.ySpeed = ySpeed;
                        xSpeed = 0;
                        ySpeed = 0;
                        addedLink = Lib.loadObject("shipLink") as MSprite;
                        addedLink.x = target.x;
                        addedLink.y = target.y;
                        addedLink.frame = 14;
                        if(Math.random() > 0.5)
                        {
                           addedLink.scaleX = -1;
                        }
                        if(Math.random() > 0.5)
                        {
                           addedLink.scaleY = -1;
                        }
                        GameplayScene.ship.links.addChild(addedLink);
                     }
                  }
                  break;
               case 3:
                  delay = delay - 1;
                  _loc1_ = 0;
                  _loc2_ = 50;
                  if(delay == 0)
                  {
                     LosedDetail.makeLosedAllChildrens(this);
                     delay = Math.max(70,300 - GameplayScene.getCurrentLevelNum() * 12);
                     target = null;
                     phase = 0;
                     frame = 0;
                     midY = 0;
                  }
                  break;
               case 2:
                  parent.globalToLocal(target.x_Global,target.y_Global,p);
                  x = p.x;
                  y = p.y;
                  r = target.r_Global + 3.141592653589793 / 2;
                  delay = delay - 1;
                  if(delay == 80)
                  {
                     dragTarget(20);
                  }
                  if(delay == 60)
                  {
                     dragTarget(-20);
                  }
                  else if(delay == 40)
                  {
                     dragTarget(20);
                  }
                  else if(delay == 20)
                  {
                     target.damageIt(target.currentHP,0,0);
                     addedLink.frame = 14;
                     dragTarget(-20);
                     xSpeed = 0;
                     ySpeed = -20;
                     phase = 3;
                     _loc3_ = Lib.loadObject("dieModule") as MSprite;
                     addChild(_loc3_);
                     _loc3_.frame = Math.random() * 4;
                     GameplayScene.spawnExplode("exp_module",target.x_Global,target.y_Global);
                     target.remove();
                  }
                  afterUpdate();
                  return;
            }
            xSpeed += (_loc1_ - x) / 40;
            xSpeed *= 0.8;
            ySpeed += (_loc2_ - y) / 40;
            ySpeed *= 0.8;
            afterUpdate();
         }
         else if(AlienHeart.isDie)
         {
            if(link)
            {
               LosedDetail.makeLosedAllChildrens(this);
               link.remove();
               link = null;
            }
            if(delay != 12003012)
            {
               delay = 12003012;
               frame = 0;
               rSpeed = -0.01;
               xSpeed = -0.2;
               ySpeed = -0.5;
            }
         }
      }
      
      private function afterUpdate() : void
      {
         linkPonts(link,x + xSpeed,y + ySpeed,0,-40);
      }
      
      private function dragTarget(param1:Number) : void
      {
         var _loc2_:Number = NaN;
         Sounder.snd(20);
         target.ySpeed = param1;
         if(target.parent && target.parent.parent is Ship)
         {
            _loc2_ = x_Global - GameplayScene.ship.x_Global;
            GameplayScene.ship.rSpeed = _loc2_ * param1 / 60000;
         }
      }
   }
}

