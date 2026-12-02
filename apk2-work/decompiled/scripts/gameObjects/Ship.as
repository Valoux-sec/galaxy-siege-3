package gameObjects
{
   import engine.Lib;
   import engine.MDisplayObject;
   import engine.MEngine;
   import engine.MSprite;
   import engine.MStage;
   import engine.sound.Sounder;
   import engine.system.Keys;
   import engine.system.stepTo;
   import engine.system.stepToR;
   import gameObjects.scenes.GameplayScene;
   import gameObjects.scenes.Hangar;
   import gameObjects.scenes.SceneBase;
   
   public class Ship extends MSprite
   {
      
      public static var chanceToRes:Number = 0.9;
      
      private static var map:Array;
      
      private static var flags:Vector.<Vector.<Boolean>>;
      
      public var modules:Vector.<Vector.<Module>> = new Vector.<Vector.<Module>>(5,true);
      
      public var allModules:Array = [];
      
      public var cabin:Cabin;
      
      public var upB:Number;
      
      public var leftB:Number;
      
      public var rightB:Number;
      
      public function Ship()
      {
         super();
      }
      
      override public function constructor() : void
      {
         var _loc1_:int = 0;
         _loc1_ = 0;
         while(_loc1_ < 5)
         {
            modules[_loc1_] = new Vector.<Module>(9,true);
            _loc1_++;
         }
      }
      
      public function save() : void
      {
         trace("ship save");
         Hangar.saveModulesList("shipModules",allModules);
      }
      
      public function load() : void
      {
         trace("ship load");
         removeAllModules();
         var _loc1_:Array = Hangar.loadModulesList("shipModules");
         for each(var _loc2_:Module in _loc1_)
         {
            _loc2_.x = _loc2_.toX = x + _loc2_.inX;
            _loc2_.y = _loc2_.toY = y + _loc2_.inY;
            addModule(_loc2_);
            _loc2_.landing();
         }
         refreshDeco();
      }
      
      public function landing(param1:Number, param2:Number) : void
      {
         chanceToRes = 0.9;
         x = param1;
         y = param2;
         r = 0;
         rSpeed = 0;
         xSpeed = 0;
         ySpeed = 0;
         scale = 1;
         for each(var _loc3_:Module in allModules)
         {
            _loc3_.landing();
         }
      }
      
      override public function destructor() : void
      {
         removeAllModules();
      }
      
      public function canAddModule(param1:Module) : Boolean
      {
         var _loc2_:Module = null;
         try
         {
            if(SceneBase.startDragShipX > -100)
            {
               return true;
            }
            _loc2_ = modules[mY(param1)][mX(param1)];
            if(_loc2_ is Cabin)
            {
               return param1 is Cabin;
            }
            if(_loc2_ && _loc2_.fuel > 0)
            {
               return getMaxFuel() > _loc2_.fuel || param1.fuel > 0;
            }
            return true;
         }
         catch(e:Error)
         {
         }
         return false;
      }
      
      public function revertModule(param1:Module) : void
      {
         param1.toX = x + SceneBase.startDragShipX * 50 - 200;
         param1.toY = y + SceneBase.startDragShipY * 50 - 100;
      }
      
      public function arangeModules() : void
      {
         allModules.sortOn("bounding",0x10 | 2);
         childrens.sortOn("y",16);
         var _loc1_:Array = [];
         for each(var _loc3_:MDisplayObject in childrens)
         {
            if(_loc3_ is Module)
            {
               _loc1_.push(_loc3_);
            }
         }
         for each(var _loc2_:Module in _loc1_)
         {
            addChild(_loc2_);
         }
      }
      
      public function addModule(param1:Module) : void
      {
         var _loc2_:Module = null;
         if(canAddModule(param1))
         {
            _loc2_ = modules[mY(param1)][mX(param1)];
            if(_loc2_)
            {
               removeModule(_loc2_);
               SceneBase.currentScene.addChild(_loc2_);
               if(SceneBase.startDragShipX > -100)
               {
                  revertModule(_loc2_);
                  Sounder.snd(34);
                  addModule(_loc2_);
                  SceneBase.startDragShipX = -10000;
               }
               else
               {
                  Sounder.snd(36);
                  SceneBase.currentScene.storeModule(_loc2_);
               }
            }
            param1.inX = mX(param1);
            param1.inY = mY(param1);
            modules[param1.inY][param1.inX] = param1;
            addChild(param1);
            param1.ship = this;
            param1.x -= x;
            param1.y -= y;
            param1.toX -= x;
            param1.toY -= y;
            allModules.push(param1);
         }
         else if(SceneBase.startDragShipX > -100)
         {
            revertModule(param1);
            addModule(param1);
            Sounder.snd(34);
            SceneBase.startDragShipX = -10000;
         }
         else
         {
            Sounder.snd(36);
            SceneBase.currentScene.storeModule(param1);
         }
      }
      
      public function removeAllModules(param1:Boolean = false) : void
      {
         var _loc2_:Module = null;
         while(allModules.length > 0)
         {
            _loc2_ = allModules[0];
            if(param1 && _loc2_.isPremium())
            {
               removeModule(_loc2_);
               Hangar.instance.storeModule(_loc2_);
            }
            else
            {
               removeModule(_loc2_);
               _loc2_.remove();
            }
         }
         removeDecorates();
      }
      
      public function removeModule(param1:Module) : void
      {
         param1.x += x;
         param1.y += y;
         param1.toX = param1.x;
         param1.toY = param1.y;
         modules[param1.inY][param1.inX] = null;
         param1.ship = null;
         allModules.splice(allModules.indexOf(param1),1);
      }
      
      public function mX(param1:Module) : int
      {
         return (param1.toX - x + 1025) / 50 - 16;
      }
      
      public function mY(param1:Module) : int
      {
         return (param1.toY - y + 1025) / 50 - 18;
      }
      
      public function g2lX(param1:Number) : int
      {
         return (param1 - x + 1025) / 50 - 16;
      }
      
      public function g2lY(param1:Number) : int
      {
         return (param1 - y + 1025) / 50 - 18;
      }
      
      private function removeDecorates() : void
      {
         var _loc2_:int = 0;
         var _loc1_:MSprite = null;
         _loc2_ = childrens.length - 1;
         while(_loc2_ >= 0)
         {
            _loc1_ = childrens[_loc2_];
            if(!(_loc1_ is Module))
            {
               _loc1_.remove();
            }
            _loc2_--;
         }
      }
      
      public function refreshDeco() : void
      {
         var _loc7_:int = 0;
         var _loc1_:Module = null;
         var _loc4_:int = 0;
         var _loc5_:int = 0;
         var _loc2_:MSprite = null;
         var _loc8_:int = 0;
         cabin = null;
         removeDecorates();
         flags = new Vector.<Vector.<Boolean>>(5,true);
         map = [];
         _loc7_ = 0;
         while(_loc7_ < 5)
         {
            flags[_loc7_] = new Vector.<Boolean>(9,true);
            map[_loc7_] = [];
            _loc7_++;
         }
         for each(var _loc9_:Module in allModules)
         {
            map[_loc9_.inY][_loc9_.inX] = _loc9_;
            if(_loc9_ is Cabin)
            {
               cabin = _loc9_ as Cabin;
               flags[cabin.inY][cabin.inX] = true;
            }
         }
         if(!cabin)
         {
            return;
         }
         for each(_loc9_ in allModules)
         {
            _loc1_ = getMapModule(_loc9_.inY + 1,_loc9_.inX + 1);
            if(_loc1_ && !getMapModule(_loc9_.inY,_loc9_.inX + 1))
            {
               addDeco("deco_corn",_loc9_.inY,_loc9_.inX + 1);
            }
            _loc1_ = getMapModule(_loc9_.inY + 1,_loc9_.inX - 1);
            if(_loc1_ && !getMapModule(_loc9_.inY,_loc9_.inX - 1))
            {
               addDeco("deco_corn_l",_loc9_.inY,_loc9_.inX - 1);
            }
         }
         for each(_loc9_ in allModules)
         {
            _loc9_.distcache = cabin.distTo(_loc9_);
         }
         allModules.sortOn("distcache",16);
         refreshLinkage();
         var _loc6_:Boolean = true;
         for each(_loc9_ in allModules)
         {
            if(!flags[_loc9_.inY][_loc9_.inX])
            {
               _loc4_ = _loc9_.inX;
               _loc5_ = _loc9_.inY;
               while(_loc4_ != cabin.inX)
               {
                  if(_loc4_ < cabin.inX)
                  {
                     _loc4_++;
                  }
                  else
                  {
                     _loc4_--;
                  }
                  addDeco("deco_h",_loc5_,_loc4_);
                  _loc2_ = getMapDeco(_loc5_,_loc4_);
                  if(!(_loc2_ && _loc2_.name == "corn") && flags[_loc5_][_loc4_])
                  {
                     break;
                  }
               }
               addDeco("deco_v",_loc5_,_loc4_);
               if(!flags[_loc5_][_loc4_])
               {
                  while(_loc5_ != cabin.inY)
                  {
                     if(_loc5_ < cabin.inY)
                     {
                        _loc5_++;
                     }
                     else
                     {
                        _loc5_--;
                     }
                     addDeco("deco_v",_loc5_,_loc4_);
                     _loc2_ = getMapDeco(_loc5_,_loc4_);
                     if(!(_loc2_ && _loc2_.name == "corn") && flags[_loc5_][_loc4_])
                     {
                        break;
                     }
                  }
               }
               refreshLinkage();
            }
            recalcBounds();
         }
         _loc7_ = 0;
         while(_loc7_ < 5)
         {
            _loc8_ = 0;
            while(_loc8_ < 9)
            {
               _loc2_ = getMapDeco(_loc7_,_loc8_);
               if(_loc2_ && _loc2_.name == "cross")
               {
                  if(!getMapAny(_loc7_,_loc8_ - 1))
                  {
                     _loc2_.animation = 104;
                  }
                  else if(!getMapAny(_loc7_,_loc8_ + 1))
                  {
                     _loc2_.animation = 105;
                  }
                  else if(!getMapAny(_loc7_ + 1,_loc8_))
                  {
                     _loc2_.animation = 103;
                  }
                  else if(!getMapAny(_loc7_ - 1,_loc8_))
                  {
                     _loc2_.animation = 102;
                  }
               }
               _loc8_++;
            }
            _loc7_++;
         }
         for each(_loc9_ in allModules)
         {
            if(!getMapAny(_loc9_.inY + 1,_loc9_.inX))
            {
               addDeco("deco_engine",_loc9_.inY + 1,_loc9_.inX);
            }
         }
         Random.seed(allModules.length + Hangar.SEED);
         var _loc3_:Boolean = false;
         _loc7_ = 4;
         while(_loc7_ >= 0)
         {
            _loc8_ = 0;
            while(_loc8_ < 9)
            {
               if(getMapDeco(_loc7_,_loc8_))
               {
                  break;
               }
               _loc9_ = getMapModule(_loc7_,_loc8_);
               if(_loc9_)
               {
                  if(!getMapModule(_loc7_ - 1,_loc8_ - 1))
                  {
                     if(_loc3_)
                     {
                        if((Random.g() & 1) != 0)
                        {
                           addDeco("deco_ant_l",_loc7_,_loc8_ - 1);
                        }
                     }
                     else
                     {
                        addDeco("deco_wing_l",_loc7_,_loc8_ - 1);
                        _loc3_ = true;
                     }
                  }
                  break;
               }
               _loc8_++;
            }
            _loc7_--;
         }
         _loc3_ = false;
         _loc7_ = 4;
         while(_loc7_ >= 0)
         {
            _loc8_ = 8;
            while(_loc8_ >= 0)
            {
               if(getMapDeco(_loc7_,_loc8_))
               {
                  break;
               }
               _loc9_ = getMapModule(_loc7_,_loc8_);
               if(_loc9_)
               {
                  if(!getMapModule(_loc7_ - 1,_loc8_ + 1))
                  {
                     if(_loc3_)
                     {
                        if((Random.g() & 0x20) != 0)
                        {
                           addDeco("deco_ant",_loc7_,_loc8_ + 1);
                        }
                     }
                     else
                     {
                        addDeco("deco_wing",_loc7_,_loc8_ + 1);
                        _loc3_ = true;
                     }
                  }
                  break;
               }
               _loc8_--;
            }
            _loc7_--;
         }
         for each(_loc9_ in allModules)
         {
            addChild(_loc9_);
         }
      }
      
      private function addDeco(param1:String, param2:int, param3:int) : void
      {
         if(getMapModule(param2,param3))
         {
            return;
         }
         var _loc4_:MSprite = getMapDeco(param2,param3);
         if(_loc4_)
         {
            if(_loc4_.name == "cross")
            {
               return;
            }
            _loc4_.remove();
            param1 = "deco_cross";
         }
         _loc4_ = Lib.loadObject(param1);
         try
         {
            map[param2][param3] = _loc4_;
         }
         catch(e:Error)
         {
         }
         addChild(_loc4_);
         _loc4_.recalcGlobals();
         _loc4_.x = param3 * 50 - 200;
         _loc4_.y = param2 * 50 - 100;
      }
      
      private function refreshLinkage() : void
      {
         var _loc2_:int = 0;
         var _loc3_:int = 0;
         var _loc4_:MSprite = null;
         var _loc1_:Boolean = true;
         while(_loc1_)
         {
            _loc1_ = false;
            _loc2_ = 0;
            while(_loc2_ < 5)
            {
               _loc3_ = 0;
               while(_loc3_ < 9)
               {
                  _loc4_ = map[_loc2_][_loc3_];
                  if(_loc4_)
                  {
                     if(flags[_loc2_][_loc3_])
                     {
                        if(getMapAny(_loc2_ + 1,_loc3_) && !flags[_loc2_ + 1][_loc3_])
                        {
                           flags[_loc2_ + 1][_loc3_] = true;
                           _loc1_ = true;
                        }
                        if(getMapAny(_loc2_ - 1,_loc3_) && !flags[_loc2_ - 1][_loc3_])
                        {
                           flags[_loc2_ - 1][_loc3_] = true;
                           _loc1_ = true;
                        }
                        if(getMapAny(_loc2_,_loc3_ + 1) && !flags[_loc2_][_loc3_ + 1])
                        {
                           flags[_loc2_][_loc3_ + 1] = true;
                           _loc1_ = true;
                        }
                        if(getMapAny(_loc2_,_loc3_ - 1) && !flags[_loc2_][_loc3_ - 1])
                        {
                           flags[_loc2_][_loc3_ - 1] = true;
                           _loc1_ = true;
                        }
                     }
                  }
                  _loc3_++;
               }
               _loc2_++;
            }
         }
      }
      
      private function getMapAny(param1:int, param2:int) : Boolean
      {
         try
         {
            return map[param1][param2];
         }
         catch(e:Error)
         {
         }
         return false;
      }
      
      private function getMapDeco(param1:int, param2:int) : MSprite
      {
         var _loc3_:MSprite = null;
         try
         {
            _loc3_ = map[param1][param2];
            if(!(_loc3_ is Module))
            {
               return _loc3_;
            }
         }
         catch(e:Error)
         {
         }
         return null;
      }
      
      private function getMapModule(param1:int, param2:int) : Module
      {
         try
         {
            return map[param1][param2] as Module;
         }
         catch(e:Error)
         {
         }
         return null;
      }
      
      public function getMaxFuel() : int
      {
         var _loc1_:int = 0;
         for each(var _loc2_:Module in allModules)
         {
            if(_loc2_.currentHP > 0)
            {
               _loc1_ += _loc2_.fuel;
            }
         }
         return _loc1_;
      }
      
      public function getFullHP() : int
      {
         var _loc1_:int = 0;
         for each(var _loc2_:Module in allModules)
         {
            _loc1_ += _loc2_.currentHP;
         }
         return _loc1_;
      }
      
      public function getCapacity() : int
      {
         var _loc1_:int = 0;
         for each(var _loc2_:Module in allModules)
         {
            if(_loc2_.currentHP > 0)
            {
               _loc1_ += _loc2_.capacity;
            }
         }
         return _loc1_;
      }
      
      override public function update() : void
      {
         if(!(MStage.currentScene is GameplayScene))
         {
            return;
         }
         if(!GameplayScene.winned)
         {
            ySpeed += (330 - y) / 110;
            ySpeed *= 0.8;
         }
         if(GameplayScene.fuel > 0 && !Module.disabled)
         {
            if(GameplayScene.fuel < 1)
            {
               Soplo.off = Math.abs(Math.cos(GameplayScene.fuel * GameplayScene.fuel * 103)) > GameplayScene.fuel;
            }
            if((Keys.is_left || Keys.is_click && MEngine.mouseX < x) && x > -leftB)
            {
               xSpeed = stepTo(xSpeed,-1,0.02);
            }
            else if((Keys.is_right || Keys.is_click && MEngine.mouseX > x) && x < 820 - rightB)
            {
               xSpeed = stepTo(xSpeed,1,0.02);
            }
            else
            {
               xSpeed = stepTo(xSpeed,0,0.02);
            }
            r = stepToR(r,xSpeed * 0.1,0.01);
         }
         else
         {
            Soplo.off = true;
            xSpeed = stepTo(xSpeed,0.2,0.01);
            rSpeed = stepToR(rSpeed,0.001,0.00001);
         }
      }
      
      public function recalcBounds() : void
      {
         var _loc1_:Number = 10000;
         var _loc3_:Number = -10000;
         var _loc2_:Number = 10000;
         for each(var _loc4_:Module in allModules)
         {
            if(_loc4_.currentHP > 0)
            {
               if(_loc1_ > _loc4_.x)
               {
                  _loc1_ = _loc4_.x;
               }
               if(_loc3_ < _loc4_.x)
               {
                  _loc3_ = _loc4_.x;
               }
               if(_loc2_ > _loc4_.y)
               {
                  _loc2_ = _loc4_.y;
               }
            }
         }
         _loc2_ -= 50;
         _loc1_ -= 50;
         _loc3_ += 50;
         if(_loc1_ < 9000)
         {
            leftB = _loc1_;
            upB = _loc2_;
            rightB = _loc3_;
         }
      }
   }
}

