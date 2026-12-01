package gameObjects
{
   import engine.Lib;
   import engine.MButton;
   import engine.MDisplayObject;
   import engine.MEngine;
   import engine.MMovieClip;
   import engine.MSprite;
   import engine.MStage;
   import engine.sound.Sounder;
   import engine.system.MLocale;
   import engine.system.stepTo;
   import gameObjects.scenes.GameplayScene;
   import gameObjects.scenes.Hangar;
   
   public class Module extends Unit
   {
      
      public static var dragTime:Boolean;
      
      public static const CABIN:int = 0;
      
      public static const CABIN_1:int = 1;
      
      public static const CABIN_2:int = 2;
      
      public static const CABIN_3:int = 3;
      
      public static const FUEL:int = 5;
      
      public static const RIFFLE:int = 10;
      
      public static const LASER:int = 15;
      
      public static const SHIELD:int = 20;
      
      public static const GRABBER:int = 25;
      
      public static const ROCKET:int = 30;
      
      public static const ALIENGUN:int = 35;
      
      public static const PLASMA:int = 36;
      
      public static const SHIELD2:int = 40;
      
      public static const CRAFTED:int = 50;
      
      public static const NUKE:int = 55;
      
      public static const HEAL:int = 56;
      
      public static const CALL:int = 57;
      
      public static var aliensVideoEnforced:Boolean;
      
      public static var attacker:MDisplayObject;
      
      public static var fuelSeed:int = 54330;
      
      public static var ship:Ship;
      
      public static var all:Array = [];
      
      public static var premPrices:Array = new Array(0,0.99,0.99,1.99,1.99,2.99,2.99,2.99,2.99,2.99,3.99,3.99,3.99,3.99);
      
      public var toX:Number;
      
      public var toY:Number;
      
      public var type:int;
      
      public var bar:MSprite;
      
      public var upgradeBtn:MSprite;
      
      public var fuel:int;
      
      public var capacity:int;
      
      public var currentLoading:int;
      
      public var loadedItems:Array;
      
      public var price:int;
      
      public var controll:int;
      
      public var acceptor:Acceptor;
      
      public var priority:int;
      
      public var gun:Gun;
      
      private var _baseImage:int;
      
      private var _seed:int;
      
      private var isButtoned:Boolean;
      
      public var isOnShipModule:Boolean;
      
      public function Module()
      {
         super();
      }
      
      public static function getInapIdByTypeAndLevl(param1:int, param2:int) : String
      {
         return typeToName(param1) + param2;
      }
      
      public static function repairContext() : void
      {
         Player.resetAllFrames();
         for each(var _loc1_:Gun in Gun.all)
         {
            _loc1_.updateFrameView();
         }
         for each(var _loc2_:Module in all)
         {
            _loc2_.updateFrameView();
         }
      }
      
      public static function getNew(param1:int, param2:int, param3:Number, param4:Number, param5:int = 0, param6:int = 0, param7:int = 0, param8:int = 0, param9:int = 0) : Module
      {
         var _loc10_:Module = Lib.loadObject("gameObjects.Module") as Module;
         _loc10_.constructor();
         _loc10_.type = param1;
         _loc10_.level = param2;
         _loc10_.gun = null;
         if(_loc10_.type == 50)
         {
            _loc10_.damage = param5;
            _loc10_.range = param6;
            _loc10_.bulletsCount = param7;
            _loc10_.HP = param8;
            _loc10_.price = param9;
         }
         _loc10_.updateView();
         _loc10_.r = 4.71238898;
         _loc10_.x = param3;
         _loc10_.toX = param3;
         _loc10_.y = param4;
         _loc10_.toY = param4;
         if(_loc10_.canVideoEnforced() && !_loc10_.isVideoEnforced())
         {
            _loc10_.upgradeBtn = Lib.loadObject("upgradeBtn") as MSprite;
            _loc10_.addChild(_loc10_.upgradeBtn);
         }
         return _loc10_;
      }
      
      public static function changeSeed() : void
      {
         fuelSeed = fuelSeed + 1;
         MEngine.debugOut(fuelSeed);
         repairContext();
      }
      
      public static function typeToName(param1:int) : String
      {
         switch(param1)
         {
            case 0:
               return "CABIN";
            case 1:
               return "CABIN_1";
            case 2:
               return "CABIN_2";
            case 3:
               return "CABIN_3";
            case 20:
               return "SHIELD";
            case 40:
               return "SHIELD2";
            case 5:
               return "FUEL";
            case 25:
               return "GRABBER";
            case 15:
               return "LASER";
            case 30:
               return "ROCKET";
            case 10:
               return "RIFFLE";
            case 35:
               return "ALIENGUN";
            case 36:
               return "PLASMA";
            case 50:
               return "CRAFTED";
            case 55:
               return "NUKE";
            case 56:
               return "HEAL";
            case 57:
               return "CALL";
            default:
               throw new Error("Unknown module type");
         }
      }
      
      public static function buttonPressed() : void
      {
         if(MButton.clickedButton)
         {
            if(MButton.clickedButton.parent is Module)
            {
               MButton.clickedButton.remove();
            }
         }
      }
      
      public static function load(param1:String) : Module
      {
         var _loc3_:int = 0;
         var _loc9_:int = 0;
         var _loc4_:int = 0;
         var _loc7_:int = 0;
         var _loc6_:int = 0;
         var _loc8_:int = 0;
         var _loc10_:int = 0;
         var _loc2_:Array = param1.split(",");
         var _loc11_:int = parseInt(_loc2_.shift());
         var _loc5_:int = parseInt(_loc2_.shift());
         if(_loc11_ == 50)
         {
            _loc3_ = parseInt(_loc2_.shift());
            _loc9_ = parseInt(_loc2_.shift());
            _loc4_ = parseInt(_loc2_.shift());
            _loc7_ = parseInt(_loc2_.shift());
            _loc6_ = parseInt(_loc2_.shift());
         }
         if(_loc2_.length > 0)
         {
            _loc8_ = parseInt(_loc2_.shift()) * 50;
            _loc10_ = parseInt(_loc2_.shift()) * 50;
         }
         return getNew(_loc11_,_loc5_,_loc8_,_loc10_,_loc3_,_loc9_,_loc4_,_loc7_,_loc6_);
      }
      
      override public function get damage() : int
      {
         if(this.isVideoEnforced())
         {
            return _damage + Math.max(1,Math.round(_damage / 5));
         }
         return _damage;
      }
      
      public function isVideoEnforced() : Boolean
      {
         return type === 35 && aliensVideoEnforced;
      }
      
      public function canVideoEnforced() : Boolean
      {
         return type === 35;
      }
      
      public function getInapId() : String
      {
         return name + level;
      }
      
      public function getTitle() : String
      {
         var _loc2_:int = 0;
         var _loc1_:String = MLocale.g(name);
         if(level > 0)
         {
            _loc2_ = level;
            if(isPremium)
            {
               _loc2_ *= 5;
            }
            _loc1_ += " " + MLocale.g("LEVEL_D").replace("%",_loc2_);
         }
         return _loc1_;
      }
      
      public function getDescText() : String
      {
         var _loc1_:String = "";
         if(isPremium)
         {
            _loc1_ += descParam("PRICE:",premPrices[level],"$");
         }
         else
         {
            _loc1_ += descParam("PRICE:",price);
         }
         _loc1_ += descParam("HP:",HP);
         if(isVideoEnforced())
         {
            _loc1_ += descParam("DAMAGE:",_damage," + " + (damage - _damage));
         }
         else
         {
            _loc1_ += descParam("DAMAGE:",damage);
         }
         _loc1_ += descParam("RANGE:",range);
         _loc1_ += descParam("CAPACITY:",capacity);
         _loc1_ += descParam("FUEL:",fuel);
         var _loc2_:String = "";
         if(bulletsCount > 1)
         {
            _loc2_ = " x " + bulletsCount;
         }
         if(isButtoned)
         {
            _loc1_ += MLocale.g("BUTTONIZED") + "\n";
         }
         if(delay > 0)
         {
            _loc1_ += descParam("RELOAD:",int(delay / 60 * 100) / 100,_loc2_);
         }
         if(MLocale.haveId(name + "_EXD"))
         {
            _loc1_ += MLocale.g(name + "_EXD");
         }
         return _loc1_;
      }
      
      public function getDescTextEx(param1:Module) : String
      {
         if(!param1)
         {
            return getDescText();
         }
         var _loc2_:String = "";
         if(isPremium)
         {
            _loc2_ += descParam("PRICE:",premPrices[level],"$");
         }
         else
         {
            _loc2_ += descParam("PRICE:",price);
         }
         _loc2_ += descParamEx("HP:",HP,param1.HP);
         if(isVideoEnforced())
         {
            _loc2_ += descParam("DAMAGE:",_damage," + " + (damage - _damage));
         }
         else
         {
            _loc2_ += descParamEx("DAMAGE:",damage,param1.damage);
         }
         _loc2_ += descParamEx("RANGE:",range,param1.range);
         _loc2_ += descParamEx("CAPACITY:",capacity,param1.capacity);
         _loc2_ += descParamEx("FUEL:",fuel,param1.fuel);
         var _loc3_:String = "";
         if(bulletsCount > 1)
         {
            _loc3_ = " x " + bulletsCount;
         }
         if(isButtoned)
         {
            _loc2_ += MLocale.g("BUTTONIZED") + "\n";
         }
         if(delay > 0)
         {
            _loc2_ += descParamEx("RELOAD:",int(delay / 60 * 100) / 100,int(param1.delay / 60 * 100) / 100,_loc3_);
         }
         if(MLocale.haveId(name + "_EXD"))
         {
            _loc2_ += MLocale.g(name + "_EXD");
         }
         return _loc2_;
      }
      
      public function get isPremium() : Boolean
      {
         return type == 36 || type == 1 || type == 2 || type == 3;
      }
      
      private function descParam(param1:String, param2:Number, param3:String = "") : String
      {
         if(param2)
         {
            return MLocale.g(param1) + " " + param2 + param3 + "\n";
         }
         return "";
      }
      
      private function descParamEx(param1:String, param2:Number, param3:Number, param4:String = "") : String
      {
         var _loc5_:Number = NaN;
         var _loc6_:String = null;
         if(param2)
         {
            _loc5_ = param2 - param3;
            if(_loc5_ != 0)
            {
               _loc6_ = "";
               if(_loc5_ > 0)
               {
                  _loc6_ += "+";
               }
               if(int(_loc5_) != _loc5_)
               {
                  _loc6_ += _loc5_.toFixed(2);
               }
               else
               {
                  _loc6_ += int(_loc5_);
               }
               param4 = _loc6_ + param4;
               param2 -= _loc5_;
            }
            return MLocale.g(param1) + " " + param2 + param4 + "\n";
         }
         return "";
      }
      
      override public function constructor() : void
      {
         isOnShipModule = false;
         acceptor = null;
         size = 2;
         all.push(this);
         toX = x;
         toY = y;
         gun = null;
         bar = null;
         super.constructor();
      }
      
      override public function onDie() : void
      {
         var _loc1_:Number = NaN;
         bar.remove();
         animSpeed = 0;
         if(gun)
         {
            gun.remove();
            gun = null;
         }
         LosedDetail.makeLosedAllChildrens(this);
         Sounder.snd(37);
         GameplayScene.tryas(55);
         animation = 81;
         frame = Math.random() * 3;
         if(type == 25)
         {
            dropAllResources();
         }
         ship.TOTAL_CABINS -= controll;
         if(ship.TOTAL_CABINS <= 0)
         {
            GameplayScene.goHome();
            Sounder.snd(25);
         }
         addChild(Lib.loadObject("exp_module"));
         if(fuel > 0 || controll > 0)
         {
            addChild(Lib.loadObject("exp_fire"));
            _loc1_ = fuel / ship.TOTAL_FUEL;
            ship.currentFuel *= 1 - _loc1_;
            ship.reclacStats();
         }
      }
      
      override public function damageIt(param1:int, param2:Number, param3:Number) : void
      {
         var _loc4_:MMovieClip = null;
         super.damageIt(param1,param2,param3);
         if(currentHP > 0)
         {
            if(type == 20 || type == 40)
            {
               if(range > 30)
               {
                  if(parent.parent is Ship)
                  {
                     _loc4_ = Lib.loadObject("shield_f") as MMovieClip;
                     _loc4_.r = Math.atan2(attacker.y_Global - y_Global,attacker.x_Global - x_Global);
                     _loc4_.x = x;
                     _loc4_.y = y;
                     _loc4_.scale = range / 64;
                     ship.guns.addChild(_loc4_);
                  }
               }
               Sounder.snd(33 + Math.random() * 1.9999999999);
            }
            else
            {
               Sounder.snd(35 + Math.random() * 1.9999999999);
               if(type <= 3)
               {
                  GameplayScene.tryas(25);
               }
            }
            refreshBar();
         }
      }
      
      public function prepareToAnimation() : void
      {
         updateView();
         init(false);
      }
      
      public function calculatePrice() : void
      {
         switch(type - 55)
         {
            case 0:
               price = 40 * level;
               break;
            case 1:
               price = 50 * level;
               break;
            case 2:
               price = 20 * level;
         }
      }
      
      public function updateView() : void
      {
         if(type == 36)
         {
            trace("plasma");
         }
         var _loc2_:int = 0;
         if(loadedItems)
         {
            loadedItems.length = 0;
         }
         animation = 44;
         var _loc1_:int = 33;
         bounds = 25;
         if(!bar)
         {
            bar = Lib.loadObject("engine.MSprite") as MSprite;
            bar.x = -18;
            bar.y = 0;
            bar.animation = 84;
         }
         addChild(bar);
         bulletType = 0;
         fuel = 0;
         capacity = 0;
         controll = 0;
         priority = 0;
         delay = 90;
         isShooter = false;
         isButtoned = false;
         name = typeToName(type);
         switch(type)
         {
            case 0:
               animation = 182;
               if(!dragTime)
               {
                  animSpeed = 0.02;
               }
               name = "CABIN";
               controll = 1;
               break;
            case 1:
               animation = 196;
               if(!dragTime)
               {
                  animSpeed = 0.021;
               }
               name = "CABIN_1";
               controll = 1;
               break;
            case 2:
               animation = 197;
               if(!dragTime)
               {
                  animSpeed = 0.022;
               }
               name = "CABIN_2";
               controll = 1;
               break;
            case 3:
               animation = 198;
               if(!dragTime)
               {
                  animSpeed = 0.023;
               }
               name = "CABIN_3";
               controll = 1;
               break;
            case 20:
               animation = 51;
               _loc2_ = 52;
               name = "SHIELD";
               bounds = range;
               break;
            case 40:
               animation = 51;
               _loc2_ = 138;
               name = "SHIELD2";
               bounds = range;
               break;
            case 5:
               _loc1_ = fuelSeed;
               animation = 51;
               _loc2_ = 54;
               name = "FUEL";
               break;
            case 25:
               name = "GRABBER";
               if(level == 1)
               {
                  addTaker("taker",0,0);
               }
               else if(level == 2)
               {
                  addTaker("taker2",0,0);
               }
               else if(level == 3)
               {
                  addTaker("taker2",-6,9,1);
                  addTaker("taker2",6,-9,1);
               }
               else
               {
                  addTaker("takerM",0,0);
               }
               currentLoading = 0;
               if(!loadedItems)
               {
                  loadedItems = [];
               }
               break;
            case 15:
               isShooter = true;
               bulletType = 1;
               name = "LASER";
               break;
            case 30:
               isShooter = true;
               bulletName = "rocket";
               name = "ROCKET";
               break;
            case 10:
               isShooter = true;
               bulletType = 0;
               name = "RIFFLE";
               break;
            case 35:
               animation = 55;
               isShooter = true;
               bulletType = 4;
               name = "ALIENGUN";
               break;
            case 36:
               isShooter = true;
               bulletType = 5;
               name = "PLASMA";
               break;
            case 50:
               isShooter = true;
               bulletType = 0;
               name = "CRAFTED";
               break;
            case 55:
               price = new Array(100,300,600)[level];
               name = "NUKE";
               HP = 20;
               addBtn("mod_nuke");
               break;
            case 56:
               price = 50 * (int(level * level) / 2 + 1);
               name = "HEAL";
               HP = 15;
               addBtn("mod_heal");
               break;
            case 57:
               price = new Array(100,300,600)[level];
               name = "CALL";
               HP = 10 * level;
               addBtn("mod_call");
         }
         Player.setModuleParameters(this);
         if(type == 20 || type == 40)
         {
            bounds = range;
         }
         currentHP = HP;
         refreshBar();
         if(isButtoned)
         {
            return;
         }
         _baseImage = _loc2_;
         _seed = _loc1_;
         updateFrameView();
         priority = level * -1000 + type;
         if(type == 25)
         {
            delay = 30;
         }
         if(isShooter)
         {
            if(!gun)
            {
               gun = Lib.loadObject("gameObjects.Gun") as Gun;
               addChild(gun);
               gun.module = this;
               gun.type = type;
               gun.level = level;
               gun.updtaeView();
               if(type == 30)
               {
                  gun.rotationSpeed /= 2;
               }
            }
         }
      }
      
      public function updateFrameView() : void
      {
         if(animation == 51)
         {
            frame = -1;
            frame = Player.getModuleFrame(_baseImage,_seed,level);
         }
         retakeCurrentAnimAndPic();
      }
      
      private function addBtn(param1:String) : void
      {
         isButtoned = true;
         var _loc2_:MButton = Lib.loadObject(param1) as MButton;
         _loc2_.enabled = !dragTime;
         addChild(_loc2_);
         _loc2_.x = 0;
         _loc2_.y = 0;
         animation = 154;
         if(level > 1)
         {
            _loc2_.addChild(Lib.loadObject("mod_btnlvl" + level));
         }
         §§push(_loc2_);
         var _loc3_:GameplayScene = GameplayScene;
         §§pop().enabled = !gameObjects.scenes.GameplayScene._gameIsEnded && !dragTime;
         delay = 0;
      }
      
      private function addTaker(param1:String, param2:Number, param3:Number, param4:int = 0) : void
      {
         var _loc5_:Taker = Lib.loadObject(param1);
         addChild(_loc5_);
         _loc5_.module = this;
         _loc5_.x = param2;
         _loc5_.y = param3;
         _loc5_.takersCount = param4;
         _loc5_.baseX = param2;
         _loc5_.baseY = param3;
      }
      
      public function dropAllResources() : void
      {
         var _loc2_:String = null;
         var _loc1_:Resource = null;
         while(loadedItems.length > 0)
         {
            _loc2_ = loadedItems.pop();
            var _loc4_:* = _loc2_;
            if("" === _loc4_)
            {
               var _temp_1:* = Hangar;
               _loc4_ = Number(_temp_1.crystals) - 1;
               var _loc3_:Hangar = _temp_1;
               gameObjects.scenes.Hangar._gold = (_loc4_ + 7) * -3;
            }
            _loc1_ = GameplayScene.spawnResource(x_Global,y_Global,_loc2_);
            _loc1_.xSpeed = Math.random() * 6 - 3;
            _loc1_.ySpeed = Math.random() * 6 - 3;
            _loc1_.moving = true;
         }
      }
      
      public function loadResource(param1:String, param2:int) : Boolean
      {
         loadedItems.push(param1);
         var _loc3_:String = param1;
         if("" !== _loc3_)
         {
            Sounder.snd(17);
         }
         else
         {
            Sounder.snd(14);
            Hangar.crystals++;
         }
         currentLoading = currentLoading + 1;
         if(currentLoading >= capacity - param2)
         {
            if(currentLoading >= capacity)
            {
               animation = 110;
            }
            return true;
         }
         return false;
      }
      
      override public function init(param1:Boolean) : void
      {
         super.init(param1);
         refreshBar();
      }
      
      public function refreshBar() : void
      {
         var _loc1_:Number = currentHP / HP;
         bar.frame = _loc1_ * 5;
         bar.y = (_loc1_ - 1) * 12;
         bar.scaleY = _loc1_ * 1.5;
      }
      
      override public function destructor() : void
      {
         upgradeBtn = null;
         currentHP = 0;
         all.splice(all.indexOf(this),1);
         if(acceptor)
         {
            acceptor.detach(this);
         }
         dispose();
      }
      
      override public function updateLogic() : void
      {
         if(currentHP > 0)
         {
            if(ship)
            {
               if(isOnShipModule)
               {
                  if(ship.xSpeed > 0)
                  {
                     if(GameplayScene.isGroundLocal(x_Global + 20,y_Global))
                     {
                        groundTouch(ship.xSpeed,x_Global + 20,y_Global);
                        xSpeed = -ship.xSpeed * 2;
                        ship.xSpeed *= -0.1;
                     }
                  }
                  else if(ship.xSpeed < 0)
                  {
                     if(GameplayScene.isGroundLocal(x_Global - 20,y_Global))
                     {
                        groundTouch(ship.xSpeed,x_Global - 20,y_Global);
                        xSpeed = -ship.xSpeed * 2;
                        ship.xSpeed *= -0.1;
                     }
                  }
                  if(ship.ySpeed > 0)
                  {
                     if(GameplayScene.isGroundLocal(x_Global,y_Global + 20))
                     {
                        groundTouch(ship.ySpeed,x_Global,y_Global + 20);
                        ySpeed = -ship.ySpeed * 2;
                        ship.ySpeed *= -0.1;
                     }
                  }
                  else if(ship.ySpeed < 0)
                  {
                     if(GameplayScene.isGroundLocal(x_Global,y_Global - 20))
                     {
                        groundTouch(ship.ySpeed,x_Global,y_Global - 20);
                        ySpeed = -ship.ySpeed * 2;
                        ship.ySpeed *= -0.1;
                     }
                  }
               }
               if(gun)
               {
                  if(!target)
                  {
                     if((GameplayScene.time & 0x0F) == 6)
                     {
                        if(type == 30)
                        {
                           findBiggestTarget();
                        }
                        else if(type == 15)
                        {
                           findShooterTarget();
                        }
                        else
                        {
                           findClosestTarget();
                        }
                     }
                  }
                  else if(!targetIsClosestThat(range + target.bounds))
                  {
                     target = null;
                  }
                  if(currentDelay <= 0)
                  {
                     if(target)
                     {
                        gun.shoot();
                     }
                  }
               }
               if(type == 20 || type == 40)
               {
                  if(currentHP < HP && GameplayScene.time % 60 == 30)
                  {
                     currentHP = stepTo(currentHP,HP,Math.min(5,HP / 20));
                     refreshBar();
                  }
               }
            }
            if(gun)
            {
               if(gun.rocket)
               {
                  if(currentDelay < delay / 2)
                  {
                     gun.rocket.visible = true;
                  }
               }
            }
         }
         if(upgradeBtn && MStage.currentScene.nameInLib !== "hangar")
         {
            upgradeBtn.remove();
            upgradeBtn = null;
         }
         rSpeed += (4.71238898 - r) / 13;
         rSpeed *= 0.8;
         xSpeed += (toX - x) / 13;
         ySpeed += (toY - y) / 13;
         xSpeed *= 0.7;
         ySpeed *= 0.7;
      }
      
      private function groundTouch(param1:Number, param2:Number, param3:Number) : void
      {
         var _loc4_:MMovieClip = null;
         param1 = Math.abs(param1);
         GameplayScene.tryas(param1 * 6);
         if(param1 > 0.9)
         {
            _loc4_ = Lib.loadObject("particleG") as MMovieClip;
            _loc4_.x = param2 - GameplayScene.currentScene.layer.x;
            _loc4_.y = param3 - GameplayScene.currentScene.layer.y;
            GameplayScene.currentScene.layer.addChild(_loc4_);
         }
      }
      
      public function save(param1:Number = NaN, param2:Number = NaN) : String
      {
         var _loc3_:String = type + "," + level;
         if(type == 50)
         {
            _loc3_ += "," + damage + "," + range + "," + bulletsCount + "," + HP + "," + price;
         }
         if(!isNaN(param1))
         {
            _loc3_ += "," + int((toX - param1 + 25) / 50) + "," + int((toY - param2 + 25) / 50);
         }
         return _loc3_;
      }
   }
}

