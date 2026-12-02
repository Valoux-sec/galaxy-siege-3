package engine.system
{
   import engine.MEngine;
   import flash.display.Stage;
   import flash.events.KeyboardEvent;
   
   public class Keys
   {
      
      public static var is_left:Boolean = false;
      
      public static var is_right:Boolean = false;
      
      public static var is_up:Boolean = false;
      
      public static var is_down:Boolean = false;
      
      public static var is_space:Boolean = false;
      
      public static var is_click:Boolean = false;
      
      public static var is_esc:Boolean = false;
      
      public static var is_1:Boolean = false;
      
      public static var is_2:Boolean = false;
      
      public static var is_3:Boolean = false;
      
      public function Keys()
      {
         super();
      }
      
      public static function init(param1:Stage) : void
      {
         param1.addEventListener("keyDown",key_down);
         param1.addEventListener("keyUp",key_up);
         param1.addEventListener("mouseDown",mouse_down);
         param1.addEventListener("touchBegin",mouse_down);
         param1.addEventListener("mouseUp",mouse_up);
         param1.addEventListener("touchEnd",mouse_up);
      }
      
      public static function resetAll() : void
      {
         is_down = is_left = is_right = is_space = is_esc = is_click = is_up = is_1 = is_2 = is_3 = false;
      }
      
      private static function mouse_down(param1:*) : void
      {
         is_click = true;
      }
      
      private static function mouse_up(param1:*) : void
      {
         is_click = false;
      }
      
      private static function key_down(param1:KeyboardEvent) : void
      {
         if(param1.keyCode === 32 || param1.keyCode === 13)
         {
            is_space = true;
         }
         else if(param1.keyCode === 27)
         {
            is_esc = true;
         }
         else if(param1.keyCode === 37 || param1.keyCode === 65)
         {
            is_left = true;
         }
         else if(param1.keyCode === 38 || param1.keyCode === 87)
         {
            is_up = true;
         }
         else if(param1.keyCode === 39 || param1.keyCode === 68)
         {
            is_right = true;
         }
         else if(param1.keyCode === 40 || param1.keyCode === 83)
         {
            is_down = true;
         }
         else if(param1.keyCode === 49 || param1.keyCode === 90 || param1.keyCode === 97)
         {
            is_1 = true;
         }
         else if(param1.keyCode === 50 || param1.keyCode === 88 || param1.keyCode === 98)
         {
            is_2 = true;
         }
         else if(param1.keyCode === 51 || param1.keyCode === 67 || param1.keyCode === 99)
         {
            is_3 = true;
         }
         if(param1.keyCode === 16777238)
         {
            param1.keyCode = 27;
         }
         MEngine.keyPresed = param1.keyCode;
      }
      
      private static function key_up(param1:KeyboardEvent) : void
      {
         if(param1.keyCode === 32 || param1.keyCode === 13)
         {
            is_space = false;
         }
         else if(param1.keyCode === 27)
         {
            is_esc = false;
         }
         if(param1.keyCode === 37 || param1.keyCode === 65)
         {
            is_left = false;
         }
         if(param1.keyCode === 38 || param1.keyCode === 87)
         {
            is_up = false;
         }
         if(param1.keyCode === 39 || param1.keyCode === 68)
         {
            is_right = false;
         }
         if(param1.keyCode === 40 || param1.keyCode === 83)
         {
            is_down = false;
         }
         else if(param1.keyCode === 49 || param1.keyCode === 90 || param1.keyCode === 97)
         {
            is_1 = false;
         }
         else if(param1.keyCode === 50 || param1.keyCode === 88 || param1.keyCode === 98)
         {
            is_2 = false;
         }
         else if(param1.keyCode === 51 || param1.keyCode === 67 || param1.keyCode === 99)
         {
            is_3 = false;
         }
      }
   }
}

